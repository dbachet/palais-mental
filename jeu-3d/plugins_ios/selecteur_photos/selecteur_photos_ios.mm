// Plugin iOS « SelecteurPhotos » : partie iOS (Objective-C++ avec ARC, sans aucun en-tête de Godot).
//
// Ouvre la photothèque avec PHPickerViewController (iOS 14+) :
// - PHPickerConfiguration créée sans PHPhotoLibrary : le sélecteur tourne hors de l'app, il ne
//   demande aucune autorisation et l'app ne voit que la photo choisie (pas de clé Info.plist) ;
// - images seulement, une seule.
// La photo (HEIC, JPEG, PNG…) est lue avec ImageIO, tournée selon son orientation EXIF, réduite à
// 1600 px au plus de côté, posée sur un fond blanc en sRVB (comme js/images.js de l'app web) et
// écrite en JPEG (qualité 0,85) dans le dossier temporaire de l'app. Son chemin est rendu à Godot
// par selecteur_photos_resultat(), sur le thread principal.

#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>
#import <PhotosUI/PhotosUI.h>
#import <UIKit/UIKit.h>

#include "selecteur_photos_ios.h"

static const CGFloat COTE_MAX = 1600.0;
static const CGFloat QUALITE_JPEG = 0.85;
static NSString *const TYPE_IMAGE = @"public.image"; // UTTypeImage.identifier
static NSString *const TYPE_JPEG = @"public.jpeg"; // UTTypeJPEG.identifier

// --- Conversion (sur un fil d'arrière-plan) ----------------------------------------------

// Lit la première image de `p_source`, la réduit et l'écrit en JPEG. Rend le chemin, ou nil
// (avec un message dans *r_erreur).
static NSString *gd_selecteur_convertir(CGImageSourceRef p_source, NSString **r_erreur) {
	if (p_source == NULL || CGImageSourceGetCount(p_source) < 1) {
		*r_erreur = @"Cette photo ne peut pas être lue.";
		return nil;
	}
	// Vignette « toujours depuis l'image » : jamais la petite vignette intégrée au fichier ;
	// WithTransform applique l'orientation EXIF (la photo est remise droite).
	NSDictionary *options = @{
		(__bridge NSString *)kCGImageSourceCreateThumbnailFromImageAlways : @YES,
		(__bridge NSString *)kCGImageSourceCreateThumbnailWithTransform : @YES,
		(__bridge NSString *)kCGImageSourceThumbnailMaxPixelSize : @(COTE_MAX),
		(__bridge NSString *)kCGImageSourceShouldCacheImmediately : @YES,
	};
	CGImageRef reduite = CGImageSourceCreateThumbnailAtIndex(p_source, 0, (__bridge CFDictionaryRef)options);
	if (reduite == NULL) {
		*r_erreur = @"Cette photo ne peut pas être lue.";
		return nil;
	}
	size_t largeur = CGImageGetWidth(reduite);
	size_t hauteur = CGImageGetHeight(reduite);
	// Par prudence, si ImageIO a rendu plus grand que demandé, on réduit encore en dessinant.
	CGFloat k = MIN((CGFloat)1.0, COTE_MAX / (CGFloat)MAX(largeur, hauteur));
	size_t largeur_finale = MAX((size_t)1, (size_t)llround(largeur * k));
	size_t hauteur_finale = MAX((size_t)1, (size_t)llround(hauteur * k));

	// Fond blanc opaque en sRVB : le JPEG n'a pas de transparence, et Godot ignore les profils de
	// couleur (une photo « Display P3 » serait sinon un peu terne).
	CGColorSpaceRef srvb = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
	CGContextRef contexte = CGBitmapContextCreate(NULL, largeur_finale, hauteur_finale, 8, 0, srvb,
			kCGImageAlphaNoneSkipLast | kCGBitmapByteOrderDefault);
	CGColorSpaceRelease(srvb);
	if (contexte == NULL) {
		CGImageRelease(reduite);
		*r_erreur = @"Pas assez de mémoire pour cette photo.";
		return nil;
	}
	CGContextSetRGBFillColor(contexte, 1.0, 1.0, 1.0, 1.0);
	CGContextFillRect(contexte, CGRectMake(0, 0, largeur_finale, hauteur_finale));
	CGContextSetInterpolationQuality(contexte, kCGInterpolationHigh);
	CGContextDrawImage(contexte, CGRectMake(0, 0, largeur_finale, hauteur_finale), reduite);
	CGImageRelease(reduite);
	CGImageRef finale = CGBitmapContextCreateImage(contexte);
	CGContextRelease(contexte);
	if (finale == NULL) {
		*r_erreur = @"Pas assez de mémoire pour cette photo.";
		return nil;
	}

	NSString *dossier = [NSTemporaryDirectory() stringByAppendingPathComponent:@"selecteur_photos"];
	[[NSFileManager defaultManager] createDirectoryAtPath:dossier withIntermediateDirectories:YES attributes:nil error:nil];
	NSString *chemin = [dossier stringByAppendingPathComponent:[NSString stringWithFormat:@"photo-%@.jpg", [[NSUUID UUID] UUIDString]]];
	NSURL *url = [NSURL fileURLWithPath:chemin];

	BOOL ecrite = NO;
	CGImageDestinationRef destination = CGImageDestinationCreateWithURL((__bridge CFURLRef)url, (__bridge CFStringRef)TYPE_JPEG, 1, NULL);
	if (destination != NULL) {
		NSDictionary *proprietes = @{ (__bridge NSString *)kCGImageDestinationLossyCompressionQuality : @(QUALITE_JPEG) };
		CGImageDestinationAddImage(destination, finale, (__bridge CFDictionaryRef)proprietes);
		ecrite = CGImageDestinationFinalize(destination);
		CFRelease(destination);
	}
	CGImageRelease(finale);
	if (!ecrite) {
		[[NSFileManager defaultManager] removeItemAtPath:chemin error:nil];
		*r_erreur = @"La photo n'a pas pu être enregistrée.";
		return nil;
	}
	return chemin;
}

static NSString *gd_selecteur_convertir_url(NSURL *p_url, NSString **r_erreur) {
	CGImageSourceRef source = CGImageSourceCreateWithURL((__bridge CFURLRef)p_url, NULL);
	NSString *chemin = gd_selecteur_convertir(source, r_erreur);
	if (source != NULL) {
		CFRelease(source);
	}
	return chemin;
}

static NSString *gd_selecteur_convertir_donnees(NSData *p_donnees, NSString **r_erreur) {
	CGImageSourceRef source = CGImageSourceCreateWithData((__bridge CFDataRef)p_donnees, NULL);
	NSString *chemin = gd_selecteur_convertir(source, r_erreur);
	if (source != NULL) {
		CFRelease(source);
	}
	return chemin;
}

// --- Le délégué du sélecteur ---------------------------------------------------------------

@interface GDSelecteurPhotosDelegue : NSObject <PHPickerViewControllerDelegate, UIAdaptivePresentationControllerDelegate>
// Vrai dès que le résultat de cette ouverture est parti (ou va partir) : jamais deux réponses.
@property(nonatomic, assign) BOOL repondu;
@end

// Le sélecteur ne garde qu'une référence faible vers son délégué : on le garde ici tant qu'il sert.
static GDSelecteurPhotosDelegue *gd_delegue_en_cours = nil;

@implementation GDSelecteurPhotosDelegue

// Toujours appelée sur le thread principal.
- (void)envoyerChemin:(NSString *)p_chemin erreur:(NSString *)p_erreur {
	selecteur_photos_resultat(p_chemin ? p_chemin.UTF8String : "", p_erreur ? p_erreur.UTF8String : "");
	if (gd_delegue_en_cours == self) {
		gd_delegue_en_cours = nil;
	}
}

// Depuis n'importe quel fil : repasse sur le thread principal.
- (void)finirAvecChemin:(NSString *)p_chemin erreur:(NSString *)p_erreur {
	dispatch_async(dispatch_get_main_queue(), ^{
		[self envoyerChemin:p_chemin erreur:p_erreur];
	});
}

// Deuxième essai, si la lecture du fichier a échoué : les octets de l'image.
- (void)chargerDonnees:(NSItemProvider *)p_fournisseur erreurAvant:(NSString *)p_erreur_avant {
	[p_fournisseur loadDataRepresentationForTypeIdentifier:TYPE_IMAGE
										 completionHandler:^(NSData *donnees, NSError *erreur_ios) {
											 NSString *erreur = p_erreur_avant ?: @"Cette photo ne peut pas être lue.";
											 NSString *chemin = nil;
											 if (donnees != nil) {
												 @autoreleasepool {
													 chemin = gd_selecteur_convertir_donnees(donnees, &erreur);
												 }
											 } else if (erreur_ios != nil) {
												 // Photo restée dans iCloud et pas de réseau, par exemple.
												 erreur = @"Cette photo n'est pas disponible sur l'iPad (iCloud ?).";
											 }
											 [self finirAvecChemin:chemin erreur:(chemin ? nil : erreur)];
										 }];
}

- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
	[picker dismissViewControllerAnimated:YES completion:nil];
	if (self.repondu) {
		return;
	}
	self.repondu = YES;
	NSItemProvider *fournisseur = results.firstObject.itemProvider;
	if (fournisseur == nil) {
		// « Annuler » : aucun résultat.
		[self envoyerChemin:nil erreur:nil];
		return;
	}
	if (![fournisseur hasItemConformingToTypeIdentifier:TYPE_IMAGE]) {
		[self envoyerChemin:nil erreur:@"Ce n'est pas une image."];
		return;
	}
	// Le fichier n'existe que pendant le rappel (fil d'arrière-plan) : on le convertit tout de suite.
	[fournisseur loadFileRepresentationForTypeIdentifier:TYPE_IMAGE
									   completionHandler:^(NSURL *url, NSError *erreur_ios) {
										   NSString *erreur = nil;
										   NSString *chemin = nil;
										   if (url != nil) {
											   @autoreleasepool {
												   chemin = gd_selecteur_convertir_url(url, &erreur);
											   }
										   }
										   if (chemin != nil) {
											   [self finirAvecChemin:chemin erreur:nil];
										   } else {
											   [self chargerDonnees:fournisseur erreurAvant:erreur];
										   }
									   }];
}

// La feuille a été fermée d'un glissement vers le bas, sans passer par « Annuler ».
- (void)presentationControllerDidDismiss:(UIPresentationController *)presentationController {
	if (self.repondu) {
		return;
	}
	self.repondu = YES;
	[self envoyerChemin:nil erreur:nil];
}

@end

// --- Ouvrir ----------------------------------------------------------------------------------

// Le contrôleur au premier plan de la fenêtre active (l'app Godot est une app SwiftUI : la racine
// est un UIHostingController qui contient la vue du jeu).
static UIViewController *gd_selecteur_controleur_visible(void) {
	UIWindow *fenetre = nil;
	for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
		if (![scene isKindOfClass:[UIWindowScene class]]) {
			continue;
		}
		for (UIWindow *w in ((UIWindowScene *)scene).windows) {
			if (w.isKeyWindow) {
				fenetre = w;
				break;
			}
			if (fenetre == nil && scene.activationState == UISceneActivationStateForegroundActive) {
				fenetre = w;
			}
		}
		if (fenetre != nil && fenetre.isKeyWindow) {
			break;
		}
	}
	UIViewController *controleur = fenetre.rootViewController;
	while (controleur.presentedViewController != nil && !controleur.presentedViewController.isBeingDismissed) {
		controleur = controleur.presentedViewController;
	}
	return controleur;
}

bool selecteur_photos_ios_ouvrir() {
	if (![NSThread isMainThread]) {
		return false;
	}
	if (gd_delegue_en_cours != nil) {
		return false; // déjà ouvert
	}
	UIViewController *controleur = gd_selecteur_controleur_visible();
	if (controleur == nil) {
		return false;
	}
	PHPickerConfiguration *configuration = [[PHPickerConfiguration alloc] init];
	configuration.filter = [PHPickerFilter imagesFilter];
	configuration.selectionLimit = 1;
	// La photo telle qu'elle est (souvent HEIC) : la conversion est faite ici, pas par iOS.
	configuration.preferredAssetRepresentationMode = PHPickerConfigurationAssetRepresentationModeCurrent;

	PHPickerViewController *selecteur = [[PHPickerViewController alloc] initWithConfiguration:configuration];
	GDSelecteurPhotosDelegue *delegue = [[GDSelecteurPhotosDelegue alloc] init];
	selecteur.delegate = delegue;
	gd_delegue_en_cours = delegue;
	// Sur iPad : une feuille au centre de l'écran (pas de popover, qui demanderait un point d'ancrage).
	selecteur.modalPresentationStyle = UIModalPresentationFormSheet;
	selecteur.presentationController.delegate = delegue;
	[controleur presentViewController:selecteur animated:YES completion:nil];
	return true;
}
