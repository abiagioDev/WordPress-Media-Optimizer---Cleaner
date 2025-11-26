#!/bin/bash

# Script DRY-RUN per vedere cosa verrebbe fatto SENZA modificare nulla
# Utile per verificare prima di eseguire l'ottimizzazione vera

set -e

# Colori per output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Contatori
thumbnails_count=0
webp_count=0
resize_needed=0
total_images=0
total_size=0
thumbnails_size=0
webp_size=0

echo -e "${BLUE}=== DRY-RUN: Analisi Ottimizzazione Immagini WordPress ===${NC}"
echo -e "${YELLOW}NOTA: Questo script NON modifica nulla, mostra solo cosa verrebbe fatto${NC}"
echo "Directory: $SCRIPT_DIR"
echo ""

# STEP 1: Conta thumbnail e crop (file con pattern -NUMxNUM.ext)
# IMPORTANTE: Matcha solo se dimensioni sono IMMEDIATAMENTE prima dell'estensione
echo -e "${YELLOW}Step 1: Analisi thumbnail e crop...${NC}"
while IFS= read -r -d '' file; do
    # Verifica che termini con -NUMxNUM.ext
    if [[ "$file" =~ -[0-9]+x[0-9]+\.(jpg|jpeg|png)$ ]]; then
        size=$(stat -f%z "$file" 2>/dev/null || echo "0")
        thumbnails_size=$((thumbnails_size + size))
        ((thumbnails_count++))

        if [[ $thumbnails_count -le 10 ]]; then
            echo "  - $(basename "$file")"
        fi
    fi
done < <(find "$SCRIPT_DIR" -type f \( -name "*-[0-9]*x[0-9]*.jpg" -o -name "*-[0-9]*x[0-9]*.jpeg" -o -name "*-[0-9]*x[0-9]*.png" \) -print0)

if [[ $thumbnails_count -gt 10 ]]; then
    echo "  ... e altri $((thumbnails_count - 10)) file"
fi

thumbnails_size_mb=$(echo "scale=2; $thumbnails_size / 1048576" | bc)
echo -e "${GREEN}→ Trovati $thumbnails_count file thumbnail/crop (circa ${thumbnails_size_mb}MB)${NC}"
echo ""

# STEP 2: Conta file webp THUMBNAIL
echo -e "${YELLOW}Step 2: Analisi webp thumbnail...${NC}"
while IFS= read -r -d '' file; do
    # Verifica che termini con -NUMxNUM.webp
    if [[ "$file" =~ -[0-9]+x[0-9]+\.webp$ ]]; then
        size=$(stat -f%z "$file" 2>/dev/null || echo "0")
        webp_size=$((webp_size + size))
        ((webp_count++))

        if [[ $webp_count -le 10 ]]; then
            echo "  - $(basename "$file")"
        fi
    fi
done < <(find "$SCRIPT_DIR" -type f -name "*-[0-9]*x[0-9]*.webp" -print0)

if [[ $webp_count -gt 10 ]]; then
    echo "  ... e altri $((webp_count - 10)) file"
fi

webp_size_mb=$(echo "scale=2; $webp_size / 1048576" | bc)
echo -e "${GREEN}→ Trovati $webp_count file webp thumbnail (circa ${webp_size_mb}MB)${NC}"
echo ""

# STEP 2.5: Conta file webp duplicati
echo -e "${YELLOW}Step 2.5: Analisi webp duplicati...${NC}"
duplicates_count=0
duplicates_size=0
while IFS= read -r -d '' webp_file; do
    if [[ -f "$webp_file" ]]; then
        original_file="${webp_file%.webp}"
        if [[ -f "$original_file" ]]; then
            size=$(stat -f%z "$webp_file" 2>/dev/null || echo "0")
            duplicates_size=$((duplicates_size + size))
            ((duplicates_count++))

            if [[ $duplicates_count -le 10 ]]; then
                echo "  - $(basename "$webp_file") (duplicato di $(basename "$original_file"))"
            fi
        fi
    fi
done < <(find "$SCRIPT_DIR" -type f \( -name "*.jpg.webp" -o -name "*.jpeg.webp" -o -name "*.png.webp" \) -print0)

if [[ $duplicates_count -gt 10 ]]; then
    echo "  ... e altri $((duplicates_count - 10)) file"
fi

duplicates_size_mb=$(echo "scale=2; $duplicates_size / 1048576" | bc)
echo -e "${GREEN}→ Trovati $duplicates_count file webp duplicati (circa ${duplicates_size_mb}MB)${NC}"
echo ""

# STEP 3: Analizza immagini da ridimensionare/comprimere
echo -e "${YELLOW}Step 3: Analisi immagini rimanenti...${NC}"
while IFS= read -r -d '' file; do
    if [[ -f "$file" ]]; then
        # Ottieni dimensioni attuali
        dimensions=$(identify -format "%wx%h" "$file" 2>/dev/null || echo "0x0")
        width=$(echo "$dimensions" | cut -d'x' -f1)
        height=$(echo "$dimensions" | cut -d'x' -f2)

        size=$(stat -f%z "$file" 2>/dev/null || echo "0")
        total_size=$((total_size + size))
        ((total_images++))

        # Verifica se serve ridimensionamento
        if [[ $width -gt 1920 ]] || [[ $height -gt 1080 ]]; then
            ((resize_needed++))
            if [[ $resize_needed -le 5 ]]; then
                echo "  - $(basename "$file"): ${width}x${height} → ridimensionare"
            fi
        fi

        # Mostra progressione ogni 100 file
        if (( total_images % 100 == 0 )); then
            echo -e "${YELLOW}  Analizzati $total_images file...${NC}"
        fi
    fi
done < <(find "$SCRIPT_DIR" -type f \( -name "*.jpg" -o -name "*.jpeg" -o -name "*.png" \) -print0)

if [[ $resize_needed -gt 5 ]]; then
    echo "  ... e altre $((resize_needed - 5)) immagini da ridimensionare"
fi

total_size_mb=$(echo "scale=2; $total_size / 1048576" | bc)
echo -e "${GREEN}→ Trovate $total_images immagini rimanenti (circa ${total_size_mb}MB)${NC}"
echo -e "${GREEN}→ Di cui $resize_needed necessitano ridimensionamento${NC}"
echo ""

# Riepilogo
freed_space=$((thumbnails_size + webp_size + duplicates_size))
freed_space_mb=$(echo "scale=2; $freed_space / 1048576" | bc)

echo -e "${BLUE}=== Riepilogo ===${NC}"
echo "File thumbnail/crop da rimuovere: $thumbnails_count (${thumbnails_size_mb}MB)"
echo "File webp thumbnail da rimuovere: $webp_count (${webp_size_mb}MB)"
echo "File webp duplicati da rimuovere: $duplicates_count (${duplicates_size_mb}MB)"
echo "Spazio liberato: ~${freed_space_mb}MB"
echo ""
echo "Immagini rimanenti: $total_images (${total_size_mb}MB)"
echo "Immagini da ridimensionare: $resize_needed"
echo "Immagini da comprimere: $total_images"
echo ""
echo -e "${GREEN}Se tutto sembra corretto, esegui:${NC}"
echo -e "${YELLOW}./optimize_images.sh${NC}"
