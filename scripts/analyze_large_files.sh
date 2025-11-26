#!/bin/bash

# Script per analizzare e catalogare i file più grandi
# Genera un file CSV con informazioni dettagliate sui file

OUTPUT_FILE="large_files_catalog.csv"
SEARCH_DIR="${1:-.}"

echo "Analisi file in corso in: $SEARCH_DIR"
echo "Generazione catalogo: $OUTPUT_FILE"

# Header del CSV
echo "filepath,size_bytes,size_mb,extension,mime_type,last_modified" > "$OUTPUT_FILE"

# Trova tutti i file (non directory) e raccoglie informazioni
find "$SEARCH_DIR" -type f \( \
    -iname "*.jpg" -o \
    -iname "*.jpeg" -o \
    -iname "*.png" -o \
    -iname "*.gif" -o \
    -iname "*.webp" -o \
    -iname "*.bmp" -o \
    -iname "*.tiff" -o \
    -iname "*.svg" -o \
    -iname "*.pdf" -o \
    -iname "*.mp4" -o \
    -iname "*.mov" -o \
    -iname "*.avi" -o \
    -iname "*.zip" -o \
    -iname "*.tar" -o \
    -iname "*.gz" \
\) -print0 | while IFS= read -r -d '' file; do
    # Ottieni dimensione in bytes
    size_bytes=$(stat -f%z "$file" 2>/dev/null || stat -c%s "$file" 2>/dev/null)

    # Calcola dimensione in MB
    size_mb=$(echo "scale=2; $size_bytes / 1048576" | bc)

    # Ottieni estensione
    extension="${file##*.}"

    # Ottieni MIME type
    mime_type=$(file -b --mime-type "$file" 2>/dev/null || echo "unknown")

    # Data ultima modifica
    last_modified=$(stat -f "%Sm" -t "%Y-%m-%d %H:%M:%S" "$file" 2>/dev/null || stat -c "%y" "$file" 2>/dev/null | cut -d'.' -f1)

    # Scrivi nel CSV (escaping delle virgole nel percorso)
    echo "\"$file\",$size_bytes,$size_mb,$extension,$mime_type,\"$last_modified\"" >> "$OUTPUT_FILE"
done

# Ordina il file per dimensione (decrescente) e crea una versione ordinata
{
    head -n 1 "$OUTPUT_FILE"  # Header
    tail -n +2 "$OUTPUT_FILE" | sort -t',' -k2 -nr  # Dati ordinati per size_bytes
} > "${OUTPUT_FILE}.tmp" && mv "${OUTPUT_FILE}.tmp" "$OUTPUT_FILE"

# Statistiche
total_files=$(tail -n +2 "$OUTPUT_FILE" | wc -l | tr -d ' ')
total_size=$(tail -n +2 "$OUTPUT_FILE" | awk -F',' '{sum+=$2} END {print sum}')
total_size_mb=$(echo "scale=2; $total_size / 1048576" | bc)
total_size_gb=$(echo "scale=2; $total_size / 1073741824" | bc)

echo ""
echo "===== ANALISI COMPLETATA ====="
echo "File analizzati: $total_files"
echo "Dimensione totale: $total_size_mb MB ($total_size_gb GB)"
echo ""
echo "Top 10 file più grandi:"
echo ""
printf "%-10s %-80s\n" "SIZE (MB)" "FILE PATH"
printf "%-10s %-80s\n" "----------" "--------------------------------------------------------------------------------"

tail -n +2 "$OUTPUT_FILE" | head -n 10 | while IFS=',' read -r filepath size_bytes size_mb rest; do
    # Rimuovi le virgolette dal filepath
    clean_path=$(echo "$filepath" | sed 's/^"//;s/"$//')
    printf "%-10s %s\n" "$size_mb" "$clean_path"
done

echo ""
echo "Catalogo completo salvato in: $OUTPUT_FILE"
