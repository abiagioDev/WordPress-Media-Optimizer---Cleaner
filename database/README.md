# 💾 Directory Database

## Istruzioni

**METTI QUI l'export SQL del tuo database WordPress**

```bash
# Esporta il database
mysqldump -u username -p database_name > export.sql

# OPPURE dal tuo hosting/phpMyAdmin
# Esporta il database e salvalo come export.sql

# Copia il file qui
cp /path/to/export.sql .
```

## File Attesi

```
database/
├── export.sql          # Il tuo export originale
├── cleaned.sql         # Verrà generato dopo la pulizia
└── backup_*.sql        # Backup automatici
```

## ⚠️ Importante

- Questa cartella è **ignorata da git** (vedi `.gitignore`)
- I tuoi file database **non verranno caricati** nel repository
- Contengono dati sensibili, **NON condividerli**

## Utilizzo Script

### Pulizia Database Export

```bash
cd ../scripts

# Test (DRY-RUN) - Analizza senza modificare
python3 clean_db_export.py \
  ../database/export.sql \
  ../database/cleaned.sql \
  --dry-run

# Applica modifiche
python3 clean_db_export.py \
  ../database/export.sql \
  ../database/cleaned.sql

# Con verifica file
python3 clean_db_export.py \
  ../database/export.sql \
  ../database/cleaned.sql \
  --uploads-dir ../uploads
```

### Aggiornamento Database Live (Connessione MySQL Diretta)

```bash
cd ../scripts

# Test (DRY-RUN)
./update_db_references.sh

# Applica modifiche (crea backup automatico)
./update_db_references.sh false
```

## Importa Database Pulito

Dopo aver pulito il database:

```bash
# Backup database corrente
mysqldump -u username -p database_name > backup-before-import.sql

# Importa il database pulito
mysql -u username -p database_name < cleaned.sql

# Svuota cache WordPress
# wp cache flush (se hai WP-CLI)
```

## Sicurezza

- ⚠️ **MAI** caricare file SQL su repository pubbliche
- 🔒 Contengono credenziali e dati sensibili
- 💾 Mantieni sempre backup multipli
