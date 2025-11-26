# WordPress Media Optimizer & Cleaner

**🌍 Available in: [Italiano](#italiano) | [English](#english)**

---

<a name="italiano"></a>
## 🇮🇹 Italiano

🧹 **Suite completa per ottimizzare, pulire e gestire i file media di WordPress**

Quando gli utenti caricano "il troiaio" sul tuo sito WordPress, questo toolkit ti salva eliminando thumbnail inutili, duplicati webp, e pulendo i riferimenti nel database.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Shell Script](https://img.shields.io/badge/Shell_Script-Bash-green.svg)](https://www.gnu.org/software/bash/)
[![Python](https://img.shields.io/badge/Python-3.6+-blue.svg)](https://www.python.org/)

## ⚡ Quick Start

```bash
# 1. Clona la repository
git clone https://github.com/abiagioDev/wordpress-media-optimizer.git
cd wordpress-media-optimizer

# 2. Copia i tuoi file
cp -r /path/to/wp-content/uploads/* uploads/
cp /path/to/database-export.sql database/

# 3. Analizza cosa verrà fatto (DRY-RUN)
cd scripts
./optimize_images_dryrun.sh

# 4. Esegui l'ottimizzazione
./optimize_images.sh

# 5. Pulisci il database
python3 clean_db_export.py ../database/export.sql ../database/cleaned.sql --uploads-dir ../uploads
```

## 📁 Struttura Repository

```
wordpress-media-optimizer/
├── scripts/              # Script di ottimizzazione
│   ├── optimize_images.sh
│   ├── optimize_images_dryrun.sh
│   ├── analyze_large_files.sh
│   ├── compress_by_threshold.sh
│   ├── clean_db_export.py
│   └── update_db_references.sh
├── uploads/             # 📂 METTI QUI i tuoi file WordPress uploads/
├── database/            # 📂 METTI QUI il tuo export SQL del database
├── docs/                # Documentazione dettagliata
└── examples/            # File di esempio
```

## 🎯 Cosa Fa

### 1. Elimina Thumbnail e File Inutili
- ✅ Rimuove thumbnail WordPress (`image-300x200.jpg`, `photo-150x150.png`)
- ✅ Elimina duplicati webp (`photo.jpg.webp` se esiste `photo.jpg`)
- ✅ **Preserva** file originali con numeri (`Banner-1280x720-1.jpg`)

### 2. Ottimizza Immagini
- Ridimensiona a max 1920x1080px
- Comprime con qualità ottimale (85%)
- Supporta JPEG, PNG, WebP

### 3. Pulisce Database
- Rimuove riferimenti a file dimensionati nel DB
- Verifica integrità file 2024/2025
- Genera report dettagliati

## 🛠️ Requisiti

### macOS (Homebrew)
```bash
brew install imagemagick pngquant optipng webp mysql-client bc
```

### Ubuntu/Debian
```bash
sudo apt install imagemagick pngquant optipng webp mysql-client bc
```

### Python
```bash
python3 --version  # Richiede Python 3.6+
```

## 📖 Guide Rapide

### Workflow Completo

```bash
# STEP 1: Copia i file
cp -r /path/to/wp-content/uploads/* uploads/

# STEP 2: Backup!
tar -czf uploads-backup-$(date +%Y%m%d).tar.gz uploads/

# STEP 3: Test (DRY-RUN)
cd scripts
./optimize_images_dryrun.sh

# STEP 4: Ottimizza file
./optimize_images.sh

# STEP 5: Analizza file grandi (opzionale)
./analyze_large_files.sh

# STEP 6: Comprimi file specifici oltre una soglia (opzionale)
./compress_by_threshold.sh 2 1  # file > 2MB → max 1MB

# STEP 7: Pulisci database
python3 clean_db_export.py \
  ../database/export.sql \
  ../database/cleaned.sql \
  --uploads-dir ../uploads

# STEP 8: Importa database pulito
mysql -u username -p database_name < ../database/cleaned.sql
```

### Solo Pulizia Thumbnail

```bash
cd scripts
./optimize_images.sh  # Rimuove solo thumbnail e duplicati
```

### Solo Database

```bash
cd scripts
python3 clean_db_export.py \
  ../database/export.sql \
  ../database/cleaned.sql \
  --dry-run  # Prima testa!
```

## 🔍 Pattern Riconosciuti

| Tipo | Pattern | Azione | Esempio |
|------|---------|--------|---------|
| Thumbnail | `-300x200.jpg` | ❌ Elimina | `image-300x200.jpg` |
| Thumbnail | `-150x150.png` | ❌ Elimina | `thumb-150x150.png` |
| Scaled | `-scaled.jpg` | ❌ Elimina | `photo-scaled.jpg` |
| Duplicato | `.jpg.webp` | ❌ Elimina (se esiste `.jpg`) | `image.jpg.webp` |
| Originale | `-1.jpg` | ✅ Mantieni | `Banner-1280x720-1.jpg` |
| Originale | `-2.webp` | ✅ Mantieni | `Photo-Final-2.webp` |

## 📊 Output e Log

Tutti gli script generano log dettagliati:

- `optimization_log.txt` - Log ottimizzazione file
- `large_files_catalog.csv` - Catalogo file ordinati per dimensione
- `compression_by_threshold_log.txt` - Log compressione
- `cleaned_cleaning_log.txt` - Log pulizia database
- `db_update_log.txt` - Log aggiornamento database MySQL

## ⚠️ Note Importanti

1. **FAI SEMPRE UN BACKUP** prima di eseguire qualsiasi operazione
2. Usa **DRY-RUN** per testare prima di applicare modifiche
3. Gli script sono **sicuri** e creano backup automatici
4. Verifica i log per controllare cosa è stato modificato

## 🚀 Esempi Avanzati

### Compressione Progressiva
```bash
# Comprimi file molto grandi prima
./compress_by_threshold.sh 10 5   # >10MB → 5MB
./compress_by_threshold.sh 5 2    # >5MB → 2MB
./compress_by_threshold.sh 2 1    # >2MB → 1MB
```

### Verifica Integrità File
```bash
# Controlla che tutti i file nel DB esistano fisicamente
python3 clean_db_export.py \
  database.sql cleaned.sql \
  --uploads-dir /path/to/uploads \
  --dry-run
```

### Solo Analisi
```bash
# Genera solo il catalogo senza modificare nulla
./analyze_large_files.sh
cat large_files_catalog.csv | head -20
```

## 🤝 Contributi

Contributi benvenuti! Se hai miglioramenti o bug fix:

1. Fork del progetto
2. Crea un branch (`git checkout -b feature/AmazingFeature`)
3. Commit delle modifiche (`git commit -m 'Add some AmazingFeature'`)
4. Push al branch (`git push origin feature/AmazingFeature`)
5. Apri una Pull Request

## 📝 License

Distribuito sotto licenza MIT. Vedi `LICENSE` per maggiori informazioni.

## 🙏 Ringraziamenti

Creato per risolvere il problema comune dei siti WordPress con upload di media non ottimizzati.

---

**⭐ Se questo progetto ti ha aiutato, lascia una stella!**

---
---

<a name="english"></a>
## 🇬🇧 English

🧹 **Complete suite to optimize, clean, and manage WordPress media files**

When users upload "junk" to your WordPress site, this toolkit saves you by removing unnecessary thumbnails, duplicate webp files, and cleaning database references.

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Shell Script](https://img.shields.io/badge/Shell_Script-Bash-green.svg)](https://www.gnu.org/software/bash/)
[![Python](https://img.shields.io/badge/Python-3.6+-blue.svg)](https://www.python.org/)

## ⚡ Quick Start

```bash
# 1. Clone the repository
git clone https://github.com/abiagioDev/wordpress-media-optimizer.git
cd wordpress-media-optimizer

# 2. Copy your files
cp -r /path/to/wp-content/uploads/* uploads/
cp /path/to/database-export.sql database/

# 3. Analyze what will be done (DRY-RUN)
cd scripts
./optimize_images_dryrun.sh

# 4. Run optimization
./optimize_images.sh

# 5. Clean the database
python3 clean_db_export.py ../database/export.sql ../database/cleaned.sql --uploads-dir ../uploads
```

## 📁 Repository Structure

```
wordpress-media-optimizer/
├── scripts/              # Optimization scripts
│   ├── optimize_images.sh
│   ├── optimize_images_dryrun.sh
│   ├── analyze_large_files.sh
│   ├── compress_by_threshold.sh
│   ├── clean_db_export.py
│   └── update_db_references.sh
├── uploads/             # 📂 PUT HERE your WordPress uploads/ folder
├── database/            # 📂 PUT HERE your SQL database export
├── docs/                # Detailed documentation
└── examples/            # Example files
```

## 🎯 What It Does

### 1. Removes Thumbnails and Unnecessary Files
- ✅ Removes WordPress thumbnails (`image-300x200.jpg`, `photo-150x150.png`)
- ✅ Deletes duplicate webp files (`photo.jpg.webp` if `photo.jpg` exists)
- ✅ **Preserves** original files with numbers (`Banner-1280x720-1.jpg`)

### 2. Optimizes Images
- Resizes to max 1920x1080px
- Compresses with optimal quality (85%)
- Supports JPEG, PNG, WebP

### 3. Cleans Database
- Removes references to sized files in DB
- Verifies file integrity for 2024/2025
- Generates detailed reports

## 🛠️ Requirements

### macOS (Homebrew)
```bash
brew install imagemagick pngquant optipng webp mysql-client bc
```

### Ubuntu/Debian
```bash
sudo apt install imagemagick pngquant optipng webp mysql-client bc
```

### Python
```bash
python3 --version  # Requires Python 3.6+
```

## 📖 Quick Guides

### Complete Workflow

```bash
# STEP 1: Copy files
cp -r /path/to/wp-content/uploads/* uploads/

# STEP 2: Backup!
tar -czf uploads-backup-$(date +%Y%m%d).tar.gz uploads/

# STEP 3: Test (DRY-RUN)
cd scripts
./optimize_images_dryrun.sh

# STEP 4: Optimize files
./optimize_images.sh

# STEP 5: Analyze large files (optional)
./analyze_large_files.sh

# STEP 6: Compress specific files above threshold (optional)
./compress_by_threshold.sh 2 1  # files > 2MB → max 1MB

# STEP 7: Clean database
python3 clean_db_export.py \
  ../database/export.sql \
  ../database/cleaned.sql \
  --uploads-dir ../uploads

# STEP 8: Import cleaned database
mysql -u username -p database_name < ../database/cleaned.sql
```

### Thumbnails Cleanup Only

```bash
cd scripts
./optimize_images.sh  # Removes only thumbnails and duplicates
```

### Database Only

```bash
cd scripts
python3 clean_db_export.py \
  ../database/export.sql \
  ../database/cleaned.sql \
  --dry-run  # Test first!
```

## 🔍 Recognized Patterns

| Type | Pattern | Action | Example |
|------|---------|--------|---------|
| Thumbnail | `-300x200.jpg` | ❌ Delete | `image-300x200.jpg` |
| Thumbnail | `-150x150.png` | ❌ Delete | `thumb-150x150.png` |
| Scaled | `-scaled.jpg` | ❌ Delete | `photo-scaled.jpg` |
| Duplicate | `.jpg.webp` | ❌ Delete (if `.jpg` exists) | `image.jpg.webp` |
| Original | `-1.jpg` | ✅ Keep | `Banner-1280x720-1.jpg` |
| Original | `-2.webp` | ✅ Keep | `Photo-Final-2.webp` |

## 📊 Output and Logs

All scripts generate detailed logs:

- `optimization_log.txt` - File optimization log
- `large_files_catalog.csv` - File catalog sorted by size
- `compression_by_threshold_log.txt` - Compression log
- `cleaned_cleaning_log.txt` - Database cleaning log
- `db_update_log.txt` - MySQL database update log

## ⚠️ Important Notes

1. **ALWAYS BACKUP** before running any operation
2. Use **DRY-RUN** to test before applying changes
3. Scripts are **safe** and create automatic backups
4. Check logs to verify what was modified

## 🚀 Advanced Examples

### Progressive Compression
```bash
# Compress very large files first
./compress_by_threshold.sh 10 5   # >10MB → 5MB
./compress_by_threshold.sh 5 2    # >5MB → 2MB
./compress_by_threshold.sh 2 1    # >2MB → 1MB
```

### File Integrity Verification
```bash
# Check that all files in DB exist physically
python3 clean_db_export.py \
  database.sql cleaned.sql \
  --uploads-dir /path/to/uploads \
  --dry-run
```

### Analysis Only
```bash
# Generate catalog only without modifying anything
./analyze_large_files.sh
cat large_files_catalog.csv | head -20
```

## 🤝 Contributions

Contributions welcome! If you have improvements or bug fixes:

1. Fork the project
2. Create a branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📝 License

Distributed under MIT License. See `LICENSE` for more information.

## 🙏 Acknowledgments

Created to solve the common problem of WordPress sites with unoptimized media uploads.

---

**⭐ If this project helped you, leave a star!**
