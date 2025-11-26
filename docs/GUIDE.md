# 📚 Guida Completa - WordPress Media Optimizer

## Indice

1. [Installazione](#installazione)
2. [Script Disponibili](#script-disponibili)
3. [Workflow Consigliato](#workflow-consigliato)
4. [Esempi Pratici](#esempi-pratici)
5. [Troubleshooting](#troubleshooting)
6. [FAQ](#faq)

---

## Installazione

### Requisiti Sistema

#### macOS
```bash
# Installa Homebrew se non ce l'hai
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Installa dipendenze
brew install imagemagick pngquant optipng webp mysql-client bc python3
```

#### Ubuntu/Debian
```bash
sudo apt update
sudo apt install imagemagick pngquant optipng webp mysql-client bc python3
```

#### CentOS/RHEL
```bash
sudo yum install epel-release
sudo yum install ImageMagick pngquant optipng libwebp-tools mysql bc python3
```

### Verifica Installazione

```bash
convert --version    # ImageMagick
pngquant --version   # pngquant
optipng --version    # optipng
cwebp -version       # WebP
mysql --version      # MySQL client
python3 --version    # Python 3.6+
```

---

## Script Disponibili

### 1. `optimize_images_dryrun.sh`
**Cosa fa**: Analizza i file senza modificare nulla

**Uso**:
```bash
cd scripts
./optimize_images_dryrun.sh
```

**Output**:
- Mostra quanti thumbnail verranno rimossi
- Mostra quanti duplicati webp verranno rimossi
- Mostra quante immagini verranno ridimensionate
- Stima dello spazio liberato

### 2. `optimize_images.sh`
**Cosa fa**: Ottimizza realmente i file

**Uso**:
```bash
cd scripts
./optimize_images.sh
```

**Operazioni**:
1. Rimuove thumbnail (`-300x200.jpg`)
2. Rimuove webp duplicati (`.jpg.webp` se esiste `.jpg`)
3. Ridimensiona immagini > 1920x1080px
4. Comprime tutte le immagini (qualità 85%)

**Opzioni**:
- Crea backup opzionale all'inizio
- Genera log dettagliato: `optimization_log.txt`

### 3. `analyze_large_files.sh`
**Cosa fa**: Crea un catalogo CSV di tutti i file ordinati per dimensione

**Uso**:
```bash
cd scripts
./analyze_large_files.sh
```

**Output**: `large_files_catalog.csv` con:
- Percorso file
- Dimensione (bytes e MB)
- Estensione
- Tipo MIME
- Data ultima modifica

### 4. `compress_by_threshold.sh`
**Cosa fa**: Comprime file oltre una soglia fino a raggiungere un target

**Uso**:
```bash
cd scripts
./compress_by_threshold.sh [soglia_min_MB] [soglia_target_MB]
```

**Esempio**:
```bash
# Comprimi file > 2MB fino a max 1MB
./compress_by_threshold.sh 2 1

# Comprimi file > 5MB fino a max 2.5MB
./compress_by_threshold.sh 5 2.5
```

**Note**:
- Riduce qualità JPEG progressivamente
- Usa pngquant + optipng per PNG
- Ricomprimi WebP con qualità inferiore
- Crea backup automatici

### 5. `clean_db_export.py`
**Cosa fa**: Pulisce export SQL rimuovendo riferimenti a file dimensionati

**Uso**:
```bash
cd scripts

# DRY-RUN (raccomandato prima!)
python3 clean_db_export.py \
  ../database/export.sql \
  ../database/cleaned.sql \
  --dry-run

# Applica modifiche
python3 clean_db_export.py \
  ../database/export.sql \
  ../database/cleaned.sql

# Con verifica integrità file
python3 clean_db_export.py \
  ../database/export.sql \
  ../database/cleaned.sql \
  --uploads-dir ../uploads
```

**Opzioni**:
- `--dry-run`: Analizza senza scrivere output
- `--quiet`: Modalità silenziosa
- `--uploads-dir`: Verifica file 2024/2025 esistenti

### 6. `update_db_references.sh`
**Cosa fa**: Aggiorna direttamente il database MySQL live

**Uso**:
```bash
cd scripts

# DRY-RUN (default)
./update_db_references.sh

# Applica modifiche (crea backup automatico!)
./update_db_references.sh false
```

**Configurazione**:
- Legge automaticamente da `wp-config.php`
- Oppure imposta manualmente:
  ```bash
  export DB_NAME='nome_database'
  export DB_USER='utente'
  export DB_PASS='password'
  ```

---

## Workflow Consigliato

### Scenario 1: Ottimizzazione Completa

```bash
# 1. BACKUP TOTALE
tar -czf backup-completo-$(date +%Y%m%d).tar.gz uploads/ database/

# 2. ANALISI
cd scripts
./optimize_images_dryrun.sh
./analyze_large_files.sh

# 3. OTTIMIZZAZIONE FILE
./optimize_images.sh

# 4. COMPRESSIONE AGGRESSIVA (opzionale)
./compress_by_threshold.sh 5 2

# 5. PULIZIA DATABASE
python3 clean_db_export.py \
  ../database/export.sql \
  ../database/cleaned.sql \
  --uploads-dir ../uploads

# 6. IMPORTA DATABASE
mysql -u user -p database < ../database/cleaned.sql

# 7. SVUOTA CACHE WORDPRESS
wp cache flush  # se hai WP-CLI
```

### Scenario 2: Solo Pulizia Thumbnail

```bash
cd scripts
./optimize_images_dryrun.sh  # Verifica
./optimize_images.sh          # Esegui
```

### Scenario 3: Solo Database

```bash
cd scripts

# Export
mysqldump -u user -p database > ../database/export.sql

# Pulisci
python3 clean_db_export.py \
  ../database/export.sql \
  ../database/cleaned.sql \
  --dry-run

# Verifica log
cat ../database/cleaned_cleaning_log.txt

# Importa
mysql -u user -p database < ../database/cleaned.sql
```

---

## Esempi Pratici

### Esempio 1: Sito con 10GB di Upload Incontrollati

```bash
# Analisi iniziale
./analyze_large_files.sh
# Output: 10.5GB, 15.234 file

# Dry-run ottimizzazione
./optimize_images_dryrun.sh
# Output: 8.234 thumbnail, 2.156 duplicati → 4.2GB liberabili

# Esegui
./optimize_images.sh
# Risultato: 6.3GB finali (40% risparmio)

# Pulizia database
python3 clean_db_export.py export.sql cleaned.sql
# Output: 8.234 riferimenti aggiornati
```

### Esempio 2: Compressione Progressiva

```bash
# Prima passata: file enormi
./compress_by_threshold.sh 10 5
# Compressi: 45 file, Risparmiati: 230MB

# Seconda passata: file grandi
./compress_by_threshold.sh 5 2
# Compressi: 156 file, Risparmiati: 420MB

# Terza passata: file medi
./compress_by_threshold.sh 2 1
# Compressi: 523 file, Risparmiati: 680MB

# Totale risparmiato: 1.33GB
```

### Esempio 3: Verifica Integrità

```bash
# Pulisci database e verifica file mancanti
python3 clean_db_export.py \
  export.sql cleaned.sql \
  --uploads-dir ../uploads

# Output:
# File 2024/2025 nel DB: 5,234
# File mancanti: 47
# Lista in: cleaned_cleaning_log.txt

# Controlla quali file mancano
grep "✗" cleaned_cleaning_log.txt
```

---

## Troubleshooting

### Errore: "command not found: convert"

**Soluzione**:
```bash
# macOS
brew install imagemagick

# Ubuntu
sudo apt install imagemagick
```

### Errore: "wp-config.php non trovato"

**Soluzione**:
```bash
# Imposta manualmente le credenziali DB
export DB_NAME='wordpress'
export DB_USER='wp_user'
export DB_PASS='password'
./update_db_references.sh
```

### Script non Eseguibile

**Soluzione**:
```bash
chmod +x scripts/*.sh
chmod +x scripts/*.py
```

### File "NoOtherLand-1280x720-1.jpg" Eliminato per Errore

**Questo NON dovrebbe più accadere!** Il pattern ora preserva file come:
- `Banner-1280x720-1.jpg` (termina con `-1`)
- `Photo-Final-2.webp` (termina con `-2`)

Elimina solo thumbnail che terminano con dimensioni:
- `image-300x200.jpg` ✓ eliminato
- `thumb-150x150.png` ✓ eliminato

### Database Troppo Grande per Python

**Soluzione**: Processa il file in chunks o usa `update_db_references.sh` per connessione diretta MySQL.

---

## FAQ

### Q: Gli script sono sicuri?
**A**: Sì! Tutti gli script:
- Offrono modalità DRY-RUN
- Creano backup automatici
- Generano log dettagliati
- Non toccano file originali (solo thumbnail)

### Q: Quanto tempo ci vuole?
**A**: Dipende dal numero di file:
- 1.000 file: ~5 minuti
- 10.000 file: ~30 minuti
- 50.000 file: ~2 ore

### Q: Posso interrompere lo script?
**A**: Sì, premi `Ctrl+C`. I file già processati rimarranno modificati.

### Q: Come ripristino un backup?
**A**:
```bash
# File
tar -xzf backup-YYYYMMDD.tar.gz

# Database
mysql -u user -p database < backup.sql
```

### Q: Funziona su Windows?
**A**: No, gli script sono per Linux/macOS. Su Windows usa WSL (Windows Subsystem for Linux).

### Q: Posso eseguirli su hosting condiviso?
**A**: Dipende. Alcuni hosting limitano l'uso di ImageMagick. Testa prima con dry-run.

---

**⭐ Hai altre domande? Apri una Issue su GitHub!**
