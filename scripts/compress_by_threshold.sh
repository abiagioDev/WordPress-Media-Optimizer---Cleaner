#!/bin/bash

# Script per comprimere file in base a soglie dimensionali
# Legge il catalogo generato da analyze_large_files.sh e comprime i file che superano la soglia minima

# Configurazione colori
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# File di input
CATALOG_FILE="large_files_catalog.csv"
LOG_FILE="compression_by_threshold_log.txt"

# Parametri (in MB)
MIN_THRESHOLD_MB="${1:-1}"      # Soglia minima: comprimi file più grandi di questo valore (default 1 MB)
TARGET_THRESHOLD_MB="${2:-0.5}" # Soglia target: comprimi fino a raggiungere questo valore (default 0.5 MB)

# Verifica che il catalogo esista
if [ ! -f "$CATALOG_FILE" ]; then
    echo -e "${RED}Errore: File catalogo '$CATALOG_FILE' non trovato${NC}"
    echo "Esegui prima: ./analyze_large_files.sh"
    exit 1
fi

# Converti soglie in bytes
MIN_THRESHOLD_BYTES=$(echo "$MIN_THRESHOLD_MB * 1048576" | bc | cut -d'.' -f1)
TARGET_THRESHOLD_BYTES=$(echo "$TARGET_THRESHOLD_MB * 1048576" | bc | cut -d'.' -f1)

echo -e "${BLUE}===== COMPRESSIONE CON SOGLIE =====${NC}"
echo "Soglia minima: $MIN_THRESHOLD_MB MB ($MIN_THRESHOLD_BYTES bytes)"
echo "Soglia target: $TARGET_THRESHOLD_MB MB ($TARGET_THRESHOLD_BYTES bytes)"
echo ""

# Inizializza log
echo "===== Compression Log - $(date) =====" > "$LOG_FILE"
echo "Min Threshold: $MIN_THRESHOLD_MB MB" >> "$LOG_FILE"
echo "Target Threshold: $TARGET_THRESHOLD_MB MB" >> "$LOG_FILE"
echo "" >> "$LOG_FILE"

# Contatori
total_processed=0
total_compressed=0
total_skipped=0
total_errors=0
space_saved=0

# Leggi il catalogo (salta l'header)
tail -n +2 "$CATALOG_FILE" | while IFS=',' read -r filepath size_bytes size_mb extension mime_type last_modified; do
    # Rimuovi virgolette dal filepath
    clean_path=$(echo "$filepath" | sed 's/^"//;s/"$//')

    # Verifica che il file esista ancora
    if [ ! -f "$clean_path" ]; then
        echo -e "${YELLOW}[SKIP]${NC} File non trovato: $clean_path"
        continue
    fi

    # Verifica se supera la soglia minima
    if [ "$size_bytes" -lt "$MIN_THRESHOLD_BYTES" ]; then
        continue
    fi

    total_processed=$((total_processed + 1))

    echo -e "${BLUE}[PROCESSING]${NC} $clean_path (${size_mb} MB)"
    echo "Processing: $clean_path ($size_bytes bytes)" >> "$LOG_FILE"

    # Determina il tipo di file e la strategia di compressione
    case "$extension" in
        jpg|jpeg|JPG|JPEG)
            # Per JPEG, calcola la qualità necessaria per raggiungere il target
            current_size=$size_bytes
            quality=85
            attempts=0
            max_attempts=5

            # Backup del file originale
            temp_file="${clean_path}.tmp"
            backup_file="${clean_path}.backup"
            cp "$clean_path" "$backup_file"

            compressed=false
            while [ "$current_size" -gt "$TARGET_THRESHOLD_BYTES" ] && [ $attempts -lt $max_attempts ]; do
                # Comprimi con qualità progressivamente più bassa
                convert "$clean_path" -quality $quality "$temp_file" 2>/dev/null

                if [ $? -eq 0 ] && [ -f "$temp_file" ]; then
                    new_size=$(stat -f%z "$temp_file" 2>/dev/null || stat -c%s "$temp_file" 2>/dev/null)

                    if [ "$new_size" -le "$TARGET_THRESHOLD_BYTES" ]; then
                        mv "$temp_file" "$clean_path"
                        compressed=true
                        saved=$((size_bytes - new_size))
                        space_saved=$((space_saved + saved))
                        new_size_mb=$(echo "scale=2; $new_size / 1048576" | bc)
                        saved_mb=$(echo "scale=2; $saved / 1048576" | bc)

                        echo -e "${GREEN}[SUCCESS]${NC} Compresso a ${new_size_mb} MB (risparmiati ${saved_mb} MB, qualità: $quality)"
                        echo "  → Success: $size_bytes → $new_size bytes (saved: $saved bytes, quality: $quality)" >> "$LOG_FILE"
                        total_compressed=$((total_compressed + 1))
                        rm -f "$backup_file"
                        break
                    else
                        current_size=$new_size
                        quality=$((quality - 10))
                        attempts=$((attempts + 1))
                    fi
                else
                    echo -e "${RED}[ERROR]${NC} Errore durante la compressione"
                    echo "  → Error: Compression failed" >> "$LOG_FILE"
                    total_errors=$((total_errors + 1))
                    mv "$backup_file" "$clean_path" 2>/dev/null
                    break
                fi
            done

            if [ "$compressed" = false ] && [ $attempts -ge $max_attempts ]; then
                echo -e "${YELLOW}[SKIP]${NC} Impossibile raggiungere la soglia target"
                echo "  → Skip: Could not reach target threshold after $max_attempts attempts" >> "$LOG_FILE"
                total_skipped=$((total_skipped + 1))
                mv "$backup_file" "$clean_path" 2>/dev/null
            fi

            rm -f "$temp_file" "$backup_file"
            ;;

        png|PNG)
            # Per PNG, usa pngquant e optipng
            backup_file="${clean_path}.backup"
            cp "$clean_path" "$backup_file"

            # Prova con pngquant
            pngquant --quality=50-85 --force --output "$clean_path" "$backup_file" 2>/dev/null

            if [ $? -eq 0 ]; then
                # Ottimizza ulteriormente con optipng
                optipng -o7 "$clean_path" 2>/dev/null

                new_size=$(stat -f%z "$clean_path" 2>/dev/null || stat -c%s "$clean_path" 2>/dev/null)

                if [ "$new_size" -le "$TARGET_THRESHOLD_BYTES" ]; then
                    saved=$((size_bytes - new_size))
                    space_saved=$((space_saved + saved))
                    new_size_mb=$(echo "scale=2; $new_size / 1048576" | bc)
                    saved_mb=$(echo "scale=2; $saved / 1048576" | bc)

                    echo -e "${GREEN}[SUCCESS]${NC} Compresso a ${new_size_mb} MB (risparmiati ${saved_mb} MB)"
                    echo "  → Success: $size_bytes → $new_size bytes (saved: $saved bytes)" >> "$LOG_FILE"
                    total_compressed=$((total_compressed + 1))
                    rm -f "$backup_file"
                else
                    echo -e "${YELLOW}[SKIP]${NC} Compresso ma non ha raggiunto il target (${new_size_mb} MB)"
                    echo "  → Partial: $size_bytes → $new_size bytes (did not reach target)" >> "$LOG_FILE"
                    total_skipped=$((total_skipped + 1))
                    rm -f "$backup_file"
                fi
            else
                echo -e "${RED}[ERROR]${NC} Errore durante la compressione PNG"
                echo "  → Error: PNG compression failed" >> "$LOG_FILE"
                total_errors=$((total_errors + 1))
                mv "$backup_file" "$clean_path" 2>/dev/null
            fi
            ;;

        webp|WEBP)
            # Per WebP, ricomprimi con qualità inferiore
            backup_file="${clean_path}.backup"
            temp_file="${clean_path}.tmp.webp"
            cp "$clean_path" "$backup_file"

            quality=75
            attempts=0
            max_attempts=5
            compressed=false

            while [ $attempts -lt $max_attempts ]; do
                cwebp -q $quality "$backup_file" -o "$temp_file" 2>/dev/null

                if [ $? -eq 0 ] && [ -f "$temp_file" ]; then
                    new_size=$(stat -f%z "$temp_file" 2>/dev/null || stat -c%s "$temp_file" 2>/dev/null)

                    if [ "$new_size" -le "$TARGET_THRESHOLD_BYTES" ]; then
                        mv "$temp_file" "$clean_path"
                        compressed=true
                        saved=$((size_bytes - new_size))
                        space_saved=$((space_saved + saved))
                        new_size_mb=$(echo "scale=2; $new_size / 1048576" | bc)
                        saved_mb=$(echo "scale=2; $saved / 1048576" | bc)

                        echo -e "${GREEN}[SUCCESS]${NC} Compresso a ${new_size_mb} MB (risparmiati ${saved_mb} MB, qualità: $quality)"
                        echo "  → Success: $size_bytes → $new_size bytes (saved: $saved bytes, quality: $quality)" >> "$LOG_FILE"
                        total_compressed=$((total_compressed + 1))
                        rm -f "$backup_file"
                        break
                    else
                        quality=$((quality - 10))
                        attempts=$((attempts + 1))
                    fi
                else
                    break
                fi
            done

            if [ "$compressed" = false ]; then
                echo -e "${YELLOW}[SKIP]${NC} Impossibile raggiungere la soglia target per WebP"
                echo "  → Skip: Could not reach target threshold" >> "$LOG_FILE"
                total_skipped=$((total_skipped + 1))
                mv "$backup_file" "$clean_path" 2>/dev/null
            fi

            rm -f "$temp_file" "$backup_file"
            ;;

        *)
            echo -e "${YELLOW}[SKIP]${NC} Tipo file non supportato: $extension"
            echo "  → Skip: Unsupported file type" >> "$LOG_FILE"
            total_skipped=$((total_skipped + 1))
            ;;
    esac

    echo "" >> "$LOG_FILE"
done

# Statistiche finali
space_saved_mb=$(echo "scale=2; $space_saved / 1048576" | bc)
space_saved_gb=$(echo "scale=2; $space_saved / 1073741824" | bc)

echo ""
echo -e "${BLUE}===== RIEPILOGO =====${NC}"
echo "File elaborati: $total_processed"
echo "File compressi con successo: $total_compressed"
echo "File saltati: $total_skipped"
echo "Errori: $total_errors"
echo "Spazio risparmiato: ${space_saved_mb} MB (${space_saved_gb} GB)"
echo ""
echo "Log salvato in: $LOG_FILE"
