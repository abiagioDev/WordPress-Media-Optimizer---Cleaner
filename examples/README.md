# Examples / Esempi

## 🇮🇹 Italiano

Questa cartella contiene file di esempio per testare gli script.

### test_edge_cases.sql

File SQL di test che contiene casi limite per verificare che i pattern regex funzionino correttamente.

**File che NON devono essere modificati** (nomi legittimi con numeri):
- `Waiting-for-Godot_Ben-Whishaw-Tom-Edden-and-Lucian-Msamati-_Photo-Marc-Brenner-1.webp`
- `photo-1.jpg`
- `image-2.png`
- `document-3.pdf`
- `file-v2.jpg`
- `logo-final-1.webp`
- `header-revised-2.jpg`

**File che DEVONO essere modificati** (thumbnails WordPress):
- `photo-150x150.jpg` → `photo.jpg`
- `image-300x200.png` → `image.png`
- `banner-1920x1080.jpg` → `banner.jpg`
- `thumb-768x432.webp` → `thumb.webp`
- `gallery-2048x1536.jpeg` → `gallery.jpeg`
- `document-scaled.pdf` → `document.pdf`
- `image-scaled.jpg` → `image.jpg`

**Casi misti**:
- `photo-1-300x200.jpg` → `photo-1.jpg` (ha sia -1 che dimensioni, rimuove solo dimensioni)
- `image-v2-scaled.jpg` → `image-v2.jpg` (ha -v2 e -scaled, rimuove solo -scaled)

### Come testare

```bash
# Testa lo script Python per pulizia database
cd ../scripts
python3 clean_db_export.py \
  ../examples/test_edge_cases.sql \
  ../examples/test_edge_cases_output.sql \
  --dry-run

# Verifica l'output
diff ../examples/test_edge_cases.sql ../examples/test_edge_cases_output.sql
```

---

## 🇬🇧 English

This folder contains example files to test the scripts.

### test_edge_cases.sql

Test SQL file containing edge cases to verify that regex patterns work correctly.

**Files that should NOT be modified** (legitimate names with numbers):
- `Waiting-for-Godot_Ben-Whishaw-Tom-Edden-and-Lucian-Msamati-_Photo-Marc-Brenner-1.webp`
- `photo-1.jpg`
- `image-2.png`
- `document-3.pdf`
- `file-v2.jpg`
- `logo-final-1.webp`
- `header-revised-2.jpg`

**Files that SHOULD be modified** (WordPress thumbnails):
- `photo-150x150.jpg` → `photo.jpg`
- `image-300x200.png` → `image.png`
- `banner-1920x1080.jpg` → `banner.jpg`
- `thumb-768x432.webp` → `thumb.webp`
- `gallery-2048x1536.jpeg` → `gallery.jpeg`
- `document-scaled.pdf` → `document.pdf`
- `image-scaled.jpg` → `image.jpg`

**Mixed cases**:
- `photo-1-300x200.jpg` → `photo-1.jpg` (has both -1 and dimensions, removes only dimensions)
- `image-v2-scaled.jpg` → `image-v2.jpg` (has -v2 and -scaled, removes only -scaled)

### How to test

```bash
# Test Python script for database cleaning
cd ../scripts
python3 clean_db_export.py \
  ../examples/test_edge_cases.sql \
  ../examples/test_edge_cases_output.sql \
  --dry-run

# Check output
diff ../examples/test_edge_cases.sql ../examples/test_edge_cases_output.sql
```
