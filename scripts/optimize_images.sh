#!/bin/bash

# Script per ottimizzare le immagini WordPress
# - Rimuove crop e thumbnail (es: -300x169.jpg, -150x150.png, -1920x1080.webp)
# - NON rimuove file webp originali, solo i thumbnail webp
# - Ridimensiona le immagini a max 1920x1080
# - Comprime le immagini

set -e

# Colori per output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="$SCRIPT_DIR/optimization_log.txt"
BACKUP_DIR="$SCRIPT_DIR/backup_$(date +%Y%m%d_%H%M%S)"

# Contatori
deleted_thumbnails=0
deleted_webp=0
resized_images=0
compressed_images=0

echo -e "${GREEN}=== Ottimizzazione Immagini WordPress ===${NC}"
echo "Directory: $SCRIPT_DIR"
echo "Log file: $LOG_FILE"
echo ""

# Chiedi conferma prima di procedere
read -p "Vuoi creare un backup prima di procedere? (s/n): " -n 1 -r
echo
if [[ $REPLY =~ ^[Ss]$ ]]; then
    echo -e "${YELLOW}Creazione backup in corso...${NC}"
    mkdir -p "$BACKUP_DIR"
    cp -R . "$BACKUP_DIR/" 2>/dev/null || true
    echo -e "${GREEN}Backup creato in: $BACKUP_DIR${NC}"
    echo ""
fi

# Inizializza log
echo "Ottimizzazione iniziata: $(date)" > "$LOG_FILE"
echo "----------------------------------------" >> "$LOG_FILE"

# STEP 1: Rimuovi thumbnail e crop (file con pattern -NUMxNUM.ext)
# IMPORTANTE: Il pattern matcha solo se le dimensioni sono IMMEDIATAMENTE prima dell'estensione
# Così: image-300x200.jpg ✓ | NoOtherLand-1280x720-1.jpg ✗ (termina con -1, non con dimensioni)
echo -e "${YELLOW}Step 1: Rimozione thumbnail e crop...${NC}"
while IFS= read -r -d '' file; do
    # Verifica che il file termini con -NUMxNUM.ext (non altri caratteri dopo le dimensioni)
    if [[ "$file" =~ -[0-9]+x[0-9]+\.(jpg|jpeg|png)$ ]]; then
        echo "Rimosso: $file" >> "$LOG_FILE"
        rm "$file"
        ((deleted_thumbnails++))
    fi
done < <(find "$SCRIPT_DIR" -type f \( -name "*-[0-9]*x[0-9]*.jpg" -o -name "*-[0-9]*x[0-9]*.jpeg" -o -name "*-[0-9]*x[0-9]*.png" \) -print0)

echo -e "${GREEN}✓ Rimossi $deleted_thumbnails file thumbnail/crop${NC}"

# STEP 2: Rimuovi file webp THUMBNAIL (solo quelli con pattern -NUMxNUM.webp)
echo -e "${YELLOW}Step 2: Rimozione webp thumbnail...${NC}"
while IFS= read -r -d '' file; do
    # Verifica che il file termini con -NUMxNUM.webp
    if [[ "$file" =~ -[0-9]+x[0-9]+\.webp$ ]]; then
        echo "Rimosso: $file" >> "$LOG_FILE"
        rm "$file"
        ((deleted_webp++))
    fi
done < <(find "$SCRIPT_DIR" -type f -name "*-[0-9]*x[0-9]*.webp" -print0)

echo -e "${GREEN}✓ Rimossi $deleted_webp file webp thumbnail${NC}"

# STEP 2.5: Rimuovi webp duplicati (es: photo.jpg.webp se esiste photo.jpg)
echo -e "${YELLOW}Step 2.5: Rimozione webp duplicati...${NC}"
deleted_duplicates=0
while IFS= read -r -d '' webp_file; do
    if [[ -f "$webp_file" ]]; then
        # Rimuovi .webp dalla fine per ottenere il nome del file originale
        original_file="${webp_file%.webp}"

        # Verifica se il file originale esiste
        if [[ -f "$original_file" ]]; then
            echo "Rimosso duplicato: $webp_file (esiste $original_file)" >> "$LOG_FILE"
            rm "$webp_file"
            ((deleted_duplicates++))
        fi
    fi
done < <(find "$SCRIPT_DIR" -type f \( -name "*.jpg.webp" -o -name "*.jpeg.webp" -o -name "*.png.webp" \) -print0)

echo -e "${GREEN}✓ Rimossi $deleted_duplicates file webp duplicati${NC}"

# STEP 3 e 4: Ridimensiona e comprimi le immagini rimanenti
echo -e "${YELLOW}Step 3-4: Ridimensionamento e compressione immagini...${NC}"
echo "Questo potrebbe richiedere diversi minuti..."

# Trova tutte le immagini rimanenti (escludendo quelle già elaborate)
while IFS= read -r -d '' file; do
    if [[ -f "$file" ]]; then
        # Ottieni dimensioni attuali
        dimensions=$(identify -format "%wx%h" "$file" 2>/dev/null || echo "0x0")
        width=$(echo "$dimensions" | cut -d'x' -f1)
        height=$(echo "$dimensions" | cut -d'x' -f2)

        # Calcola dimensione file originale
        original_size=$(stat -f%z "$file" 2>/dev/null || echo "0")

        needs_resize=false

        # Verifica se serve ridimensionamento
        if [[ $width -gt 1920 ]] || [[ $height -gt 1080 ]]; then
            needs_resize=true
        fi

        # Ridimensiona e comprimi
        if [[ "$needs_resize" == true ]]; then
            # Ridimensiona mantenendo aspect ratio
            mogrify -resize '1920x1080>' -quality 85 -strip "$file" 2>/dev/null || true
            ((resized_images++))
            echo "Ridimensionato e compresso: $file" >> "$LOG_FILE"
        else
            # Solo compressione
            mogrify -quality 85 -strip "$file" 2>/dev/null || true
        fi

        ((compressed_images++))

        # Mostra progressione ogni 50 file
        if (( compressed_images % 50 == 0 )); then
            echo -e "${YELLOW}Processati $compressed_images file...${NC}"
        fi
    fi
done < <(find "$SCRIPT_DIR" -type f \( -name "*.jpg" -o -name "*.jpeg" -o -name "*.png" \) -print0)

echo -e "${GREEN}✓ Ridimensionate $resized_images immagini${NC}"
echo -e "${GREEN}✓ Compresse $compressed_images immagini totali${NC}"

# Calcola spazio risparmiato
echo ""
echo -e "${GREEN}=== Riepilogo Ottimizzazione ===${NC}"
echo "Thumbnail/crop rimossi: $deleted_thumbnails"
echo "File webp thumbnail rimossi: $deleted_webp"
echo "File webp duplicati rimossi: $deleted_duplicates"
echo "Immagini ridimensionate: $resized_images"
echo "Immagini compresse: $compressed_images"

# Aggiungi riepilogo al log
echo "" >> "$LOG_FILE"
echo "----------------------------------------" >> "$LOG_FILE"
echo "Ottimizzazione completata: $(date)" >> "$LOG_FILE"
echo "Thumbnail/crop rimossi: $deleted_thumbnails" >> "$LOG_FILE"
echo "File webp thumbnail rimossi: $deleted_webp" >> "$LOG_FILE"
echo "File webp duplicati rimossi: $deleted_duplicates" >> "$LOG_FILE"
echo "Immagini ridimensionate: $resized_images" >> "$LOG_FILE"
echo "Immagini compresse: $compressed_images" >> "$LOG_FILE"

echo ""
echo -e "${GREEN}Ottimizzazione completata!${NC}"
echo "Controlla il log per i dettagli: $LOG_FILE"
