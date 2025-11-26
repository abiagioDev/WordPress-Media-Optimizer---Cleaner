# 📂 Directory Uploads

## Istruzioni

**METTI QUI i file dalla cartella `wp-content/uploads` del tuo WordPress**

```bash
# Copia i tuoi file uploads qui
cp -r /path/to/wordpress/wp-content/uploads/* .

# OPPURE usa rsync per preservare permessi
rsync -av /path/to/wordpress/wp-content/uploads/ .
```

## Struttura Tipica

Dopo aver copiato i file, dovresti avere qualcosa del genere:

```
uploads/
├── 2024/
│   ├── 01/
│   ├── 02/
│   └── ...
├── 2025/
│   ├── 01/
│   ├── 02/
│   └── ...
└── altri file...
```

## ⚠️ Importante

- Questa cartella è **ignorata da git** (vedi `.gitignore`)
- I tuoi file **non verranno caricati** nel repository
- Fai sempre un **backup** prima di eseguire gli script

## Prossimi Passi

Una volta copiati i file, torna alla cartella `scripts/` ed esegui:

```bash
cd ../scripts
./optimize_images_dryrun.sh  # Test prima!
```
