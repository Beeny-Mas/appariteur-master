#!/usr/bin/env python3
"""
Script pour générer des icônes de notification Android à partir de logo.png
Les icônes de notification Android doivent être en silhouette (alpha uniquement, blanc)
"""

from PIL import Image
import os

def create_notification_icon(input_path, output_dir, name="ic_notification"):
    """
    Crée des icônes de notification Android dans différentes résolutions
    """
    
    # Définir les tailles pour chaque densité
    sizes = {
        'mdpi': 24,
        'hdpi': 36,
        'xhdpi': 48,
        'xxhdpi': 72,
        'xxxhdpi': 96
    }
    
    # Charger l'image source
    img = Image.open(input_path)
    
    # Convertir en RGBA si nécessaire
    if img.mode != 'RGBA':
        img = img.convert('RGBA')
    
    for density, size in sizes.items():
        # Créer le répertoire de sortie si nécessaire
        output_subdir = os.path.join(output_dir, f'drawable-{density}')
        os.makedirs(output_subdir, exist_ok=True)
        
        # Redimensionner l'image
        resized = img.resize((size, size), Image.Resampling.LANCZOS)
        
        # Créer une image silhouette (blanc avec alpha)
        # On prend le canal alpha de l'image originale et on le met en blanc
        silhouette = Image.new('RGBA', (size, size), (255, 255, 255, 0))
        
        # Extraire le canal alpha de l'image redimensionnée
        if resized.mode == 'RGBA':
            # Prendre l'alpha ou créer un masque basé sur la luminosité
            r, g, b, a = resized.split()
            
            # Convertir en niveaux de gris pour obtenir la forme
            gray = resized.convert('L')
            
            # Créer une image blanche avec l'alpha de l'image originale
            white_pixels = Image.new('RGBA', (size, size), (255, 255, 255, 255))
            
            # Utiliser le canal alpha comme masque
            # Si l'image a déjà un bon alpha, on l'utilise
            # Sinon on utilise la luminosité
            try:
                silhouette = Image.composite(white_pixels, Image.new('RGBA', (size, size), (0, 0, 0, 0)), a)
            except:
                # Utiliser la luminosité comme masque
                silhouette = Image.composite(white_pixels, Image.new('RGBA', (size, size), (0, 0, 0, 0)), gray)
        
        # Sauvegarder
        output_path = os.path.join(output_subdir, f'{name}.png')
        silhouette.save(output_path, 'PNG')
        print(f"✓ Créé: {output_path}")

def main():
    # Chemins
    script_dir = os.path.dirname(os.path.abspath(__file__))
    input_image = os.path.join(script_dir, 'assets', 'images', 'logo.png')
    output_dir = os.path.join(script_dir, 'android', 'app', 'src', 'main', 'res')
    
    # Vérifier que l'image source existe
    if not os.path.exists(input_image):
        print(f"❌ Erreur: {input_image} n'existe pas")
        return
    
    print(f"📱 Génération des icônes de notification à partir de {input_image}")
    print(f"📁 Répertoire de sortie: {output_dir}")
    print()
    
    # Générer les icônes
    create_notification_icon(input_image, output_dir, 'ic_notification')
    
    print()
    print("✅ Icônes de notification générées avec succès!")
    print()
    print("Note: Les icônes de notification Android sont en silhouette blanche.")
    print("Si le résultat n'est pas satisfaisant, vous pouvez:")
    print("1. Créer une version simplifiée de votre logo (silhouette)")
    print("2. Utiliser un outil comme Android Asset Studio")

if __name__ == '__main__':
    main()


