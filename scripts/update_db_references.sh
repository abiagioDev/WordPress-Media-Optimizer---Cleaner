#!/bin/bash

# Script per aggiornare i riferimenti nel database WordPress
# Rimuove i suffissi -dimensionexdimensione e -scaled dai riferimenti ai file

# Configurazione colori
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configurazione database - MODIFICA QUESTI VALORI
DB_NAME="${DB_NAME:-}"
DB_USER="${DB_USER:-}"
DB_PASS="${DB_PASS:-}"
DB_HOST="${DB_HOST:-localhost}"
DB_PREFIX="${DB_PREFIX:-wp_}"

# Modalità dry-run (default: true)
DRY_RUN="${1:-true}"

LOG_FILE="db_update_log.txt"
BACKUP_FILE="db_backup_$(date +%Y%m%d_%H%M%S).sql"

echo -e "${BLUE}===== AGGIORNAMENTO RIFERIMENTI DATABASE WORDPRESS =====${NC}"
echo ""

# Verifica configurazione database
if [ -z "$DB_NAME" ] || [ -z "$DB_USER" ]; then
    echo -e "${YELLOW}Configurazione database non trovata. Tento di leggere da wp-config.php${NC}"

    # Cerca wp-config.php nella directory parent
    WP_CONFIG=""
    if [ -f "../../wp-config.php" ]; then
        WP_CONFIG="../../wp-config.php"
    elif [ -f "../../../wp-config.php" ]; then
        WP_CONFIG="../../../wp-config.php"
    elif [ -f "../../../../wp-config.php" ]; then
        WP_CONFIG="../../../../wp-config.php"
    fi

    if [ -n "$WP_CONFIG" ]; then
        echo "Trovato wp-config.php in: $WP_CONFIG"

        # Estrai configurazione database
        DB_NAME=$(grep "define.*'DB_NAME'" "$WP_CONFIG" | cut -d "'" -f 4)
        DB_USER=$(grep "define.*'DB_USER'" "$WP_CONFIG" | cut -d "'" -f 4)
        DB_PASS=$(grep "define.*'DB_PASSWORD'" "$WP_CONFIG" | cut -d "'" -f 4)
        DB_HOST=$(grep "define.*'DB_HOST'" "$WP_CONFIG" | cut -d "'" -f 4)
        DB_PREFIX=$(grep "table_prefix" "$WP_CONFIG" | cut -d "'" -f 2)

        echo "Database: $DB_NAME"
        echo "User: $DB_USER"
        echo "Host: $DB_HOST"
        echo "Prefix: $DB_PREFIX"
    else
        echo -e "${RED}Errore: wp-config.php non trovato${NC}"
        echo "Imposta manualmente le variabili d'ambiente:"
        echo "  export DB_NAME='nome_database'"
        echo "  export DB_USER='utente'"
        echo "  export DB_PASS='password'"
        echo "  export DB_HOST='localhost'"
        echo "  export DB_PREFIX='wp_'"
        exit 1
    fi
fi

# Verifica connessione database
echo ""
echo "Verifica connessione al database..."
if ! mysql -h"$DB_HOST" -u"$DB_USER" -p"$DB_PASS" "$DB_NAME" -e "SELECT 1;" &>/dev/null; then
    echo -e "${RED}Errore: impossibile connettersi al database${NC}"
    exit 1
fi
echo -e "${GREEN}Connessione al database OK${NC}"
echo ""

# Modalità
if [ "$DRY_RUN" = "false" ]; then
    echo -e "${YELLOW}ATTENZIONE: Modalità SCRITTURA attiva${NC}"
    echo "Verrà creato un backup del database in: $BACKUP_FILE"
    echo ""
    read -p "Continuare? (y/n) " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        echo "Operazione annullata"
        exit 0
    fi

    # Backup database
    echo "Creazione backup database..."
    mysqldump -h"$DB_HOST" -u"$DB_USER" -p"$DB_PASS" "$DB_NAME" > "$BACKUP_FILE"

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}Backup creato con successo${NC}"
    else
        echo -e "${RED}Errore durante il backup. Operazione annullata${NC}"
        exit 1
    fi
else
    echo -e "${GREEN}Modalità DRY-RUN attiva (nessuna modifica verrà effettuata)${NC}"
fi

echo ""
echo "Inizializzazione log..."
echo "===== Database Update Log - $(date) =====" > "$LOG_FILE"
echo "Mode: $([ "$DRY_RUN" = "true" ] && echo "DRY-RUN" || echo "WRITE")" >> "$LOG_FILE"
echo "Database: $DB_NAME" >> "$LOG_FILE"
echo "" >> "$LOG_FILE"

# Contatori
total_posts_updated=0
total_postmeta_updated=0
total_options_updated=0
total_content_updated=0

echo -e "${BLUE}===== ANALISI E AGGIORNAMENTO =====${NC}"
echo ""

# 1. Aggiorna wp_posts (guid e post_content)
echo "1. Analisi tabella ${DB_PREFIX}posts..."

# Pattern per trovare file con suffissi dimensionali o -scaled
# Esempi: image-300x200.jpg ✓, NoOtherLand-1280x720-1.jpg ✗ (termina con -1)
# IMPORTANTE: Dimensioni/scaled devono essere IMMEDIATAMENTE prima dell'estensione
# Per MySQL REGEXP: usa $ per fine stringa dopo l'estensione
PATTERN_REGEX='(-[0-9]+x[0-9]+|-scaled)\.(jpg|jpeg|png|gif|webp|pdf)$'

# Query per trovare i post con riferimenti da aggiornare
QUERY="SELECT ID, post_title, guid, post_content
       FROM ${DB_PREFIX}posts
       WHERE post_type = 'attachment'
       AND (guid REGEXP '$PATTERN_REGEX' OR post_content REGEXP '$PATTERN_REGEX');"

# Esegui query e processa risultati
mysql -h"$DB_HOST" -u"$DB_USER" -p"$DB_PASS" "$DB_NAME" -sN -e "$QUERY" | while IFS=$'\t' read -r id title guid content; do
    # Rimuovi suffissi dal GUID
    new_guid=$(echo "$guid" | sed -E 's/(-[0-9]+x[0-9]+|-scaled)(\.(jpg|jpeg|png|gif|webp|pdf))/\2/gi')

    # Rimuovi suffissi dal contenuto
    new_content=$(echo "$content" | sed -E 's/(-[0-9]+x[0-9]+|-scaled)(\.(jpg|jpeg|png|gif|webp|pdf))/\2/gi')

    if [ "$guid" != "$new_guid" ] || [ "$content" != "$new_content" ]; then
        echo "  Post ID $id: $title"
        echo "    Old GUID: $guid"
        echo "    New GUID: $new_guid"

        echo "Post ID: $id" >> "$LOG_FILE"
        echo "  Title: $title" >> "$LOG_FILE"
        echo "  Old GUID: $guid" >> "$LOG_FILE"
        echo "  New GUID: $new_guid" >> "$LOG_FILE"

        if [ "$DRY_RUN" = "false" ]; then
            # Escape per SQL
            escaped_new_guid=$(echo "$new_guid" | sed "s/'/''/g")
            escaped_new_content=$(echo "$new_content" | sed "s/'/''/g")

            UPDATE_QUERY="UPDATE ${DB_PREFIX}posts
                          SET guid = '$escaped_new_guid',
                              post_content = '$escaped_new_content'
                          WHERE ID = $id;"

            mysql -h"$DB_HOST" -u"$DB_USER" -p"$DB_PASS" "$DB_NAME" -e "$UPDATE_QUERY"

            if [ $? -eq 0 ]; then
                echo "  → Aggiornato" >> "$LOG_FILE"
                total_posts_updated=$((total_posts_updated + 1))
            else
                echo "  → Errore" >> "$LOG_FILE"
            fi
        else
            echo "  → [DRY-RUN] Sarebbe stato aggiornato" >> "$LOG_FILE"
            total_posts_updated=$((total_posts_updated + 1))
        fi

        echo "" >> "$LOG_FILE"
    fi
done

echo "  Trovati: $total_posts_updated post da aggiornare"
echo ""

# 2. Aggiorna wp_postmeta (_wp_attached_file, _wp_attachment_metadata)
echo "2. Analisi tabella ${DB_PREFIX}postmeta..."

# Trova metadati con percorsi file
QUERY="SELECT meta_id, post_id, meta_key, meta_value
       FROM ${DB_PREFIX}postmeta
       WHERE meta_key IN ('_wp_attached_file', '_wp_attachment_metadata')
       AND meta_value REGEXP '$PATTERN_REGEX';"

mysql -h"$DB_HOST" -u"$DB_USER" -p"$DB_PASS" "$DB_NAME" -sN -e "$QUERY" | while IFS=$'\t' read -r meta_id post_id meta_key meta_value; do
    # Rimuovi suffissi
    new_value=$(echo "$meta_value" | sed -E 's/(-[0-9]+x[0-9]+|-scaled)(\.(jpg|jpeg|png|gif|webp|pdf))/\2/gi')

    if [ "$meta_value" != "$new_value" ]; then
        echo "  Meta ID $meta_id (Post ID $post_id) - $meta_key"

        echo "Meta ID: $meta_id (Post ID: $post_id)" >> "$LOG_FILE"
        echo "  Key: $meta_key" >> "$LOG_FILE"
        echo "  Old Value: $meta_value" >> "$LOG_FILE"
        echo "  New Value: $new_value" >> "$LOG_FILE"

        if [ "$DRY_RUN" = "false" ]; then
            escaped_new_value=$(echo "$new_value" | sed "s/'/''/g")

            UPDATE_QUERY="UPDATE ${DB_PREFIX}postmeta
                          SET meta_value = '$escaped_new_value'
                          WHERE meta_id = $meta_id;"

            mysql -h"$DB_HOST" -u"$DB_USER" -p"$DB_PASS" "$DB_NAME" -e "$UPDATE_QUERY"

            if [ $? -eq 0 ]; then
                echo "  → Aggiornato" >> "$LOG_FILE"
                total_postmeta_updated=$((total_postmeta_updated + 1))
            else
                echo "  → Errore" >> "$LOG_FILE"
            fi
        else
            echo "  → [DRY-RUN] Sarebbe stato aggiornato" >> "$LOG_FILE"
            total_postmeta_updated=$((total_postmeta_updated + 1))
        fi

        echo "" >> "$LOG_FILE"
    fi
done

echo "  Trovati: $total_postmeta_updated metadati da aggiornare"
echo ""

# 3. Aggiorna contenuti di post e pagine che contengono riferimenti a immagini
echo "3. Analisi contenuti post e pagine..."

QUERY="SELECT ID, post_title, post_content
       FROM ${DB_PREFIX}posts
       WHERE post_type IN ('post', 'page')
       AND post_content REGEXP '$PATTERN_REGEX';"

mysql -h"$DB_HOST" -u"$DB_USER" -p"$DB_PASS" "$DB_NAME" -sN -e "$QUERY" | while IFS=$'\t' read -r id title content; do
    new_content=$(echo "$content" | sed -E 's/(-[0-9]+x[0-9]+|-scaled)(\.(jpg|jpeg|png|gif|webp|pdf))/\2/gi')

    if [ "$content" != "$new_content" ]; then
        echo "  Post/Page ID $id: $title"

        echo "Post/Page ID: $id" >> "$LOG_FILE"
        echo "  Title: $title" >> "$LOG_FILE"
        echo "  Content updated" >> "$LOG_FILE"

        if [ "$DRY_RUN" = "false" ]; then
            escaped_new_content=$(echo "$new_content" | sed "s/'/''/g")

            UPDATE_QUERY="UPDATE ${DB_PREFIX}posts
                          SET post_content = '$escaped_new_content'
                          WHERE ID = $id;"

            mysql -h"$DB_HOST" -u"$DB_USER" -p"$DB_PASS" "$DB_NAME" -e "$UPDATE_QUERY"

            if [ $? -eq 0 ]; then
                echo "  → Aggiornato" >> "$LOG_FILE"
                total_content_updated=$((total_content_updated + 1))
            else
                echo "  → Errore" >> "$LOG_FILE"
            fi
        else
            echo "  → [DRY-RUN] Sarebbe stato aggiornato" >> "$LOG_FILE"
            total_content_updated=$((total_content_updated + 1))
        fi

        echo "" >> "$LOG_FILE"
    fi
done

echo "  Trovati: $total_content_updated contenuti da aggiornare"
echo ""

# 4. Aggiorna wp_options (per widget, menu, ecc.)
echo "4. Analisi tabella ${DB_PREFIX}options..."

QUERY="SELECT option_id, option_name, option_value
       FROM ${DB_PREFIX}options
       WHERE option_value REGEXP '$PATTERN_REGEX';"

mysql -h"$DB_HOST" -u"$DB_USER" -p"$DB_PASS" "$DB_NAME" -sN -e "$QUERY" | while IFS=$'\t' read -r option_id option_name option_value; do
    new_value=$(echo "$option_value" | sed -E 's/(-[0-9]+x[0-9]+|-scaled)(\.(jpg|jpeg|png|gif|webp|pdf))/\2/gi')

    if [ "$option_value" != "$new_value" ]; then
        echo "  Option ID $option_id: $option_name"

        echo "Option ID: $option_id" >> "$LOG_FILE"
        echo "  Name: $option_name" >> "$LOG_FILE"

        if [ "$DRY_RUN" = "false" ]; then
            escaped_new_value=$(echo "$new_value" | sed "s/'/''/g")

            UPDATE_QUERY="UPDATE ${DB_PREFIX}options
                          SET option_value = '$escaped_new_value'
                          WHERE option_id = $option_id;"

            mysql -h"$DB_HOST" -u"$DB_USER" -p"$DB_PASS" "$DB_NAME" -e "$UPDATE_QUERY"

            if [ $? -eq 0 ]; then
                echo "  → Aggiornato" >> "$LOG_FILE"
                total_options_updated=$((total_options_updated + 1))
            else
                echo "  → Errore" >> "$LOG_FILE"
            fi
        else
            echo "  → [DRY-RUN] Sarebbe stato aggiornato" >> "$LOG_FILE"
            total_options_updated=$((total_options_updated + 1))
        fi

        echo "" >> "$LOG_FILE"
    fi
done

echo "  Trovati: $total_options_updated opzioni da aggiornare"
echo ""

# Riepilogo
total_updates=$((total_posts_updated + total_postmeta_updated + total_content_updated + total_options_updated))

echo -e "${BLUE}===== RIEPILOGO =====${NC}"
echo "Post attachment aggiornati: $total_posts_updated"
echo "Metadati aggiornati: $total_postmeta_updated"
echo "Contenuti aggiornati: $total_content_updated"
echo "Opzioni aggiornate: $total_options_updated"
echo "Totale aggiornamenti: $total_updates"
echo ""

if [ "$DRY_RUN" = "false" ]; then
    echo -e "${GREEN}Aggiornamenti completati${NC}"
    echo "Backup salvato in: $BACKUP_FILE"
    echo ""
    echo -e "${YELLOW}IMPORTANTE: Svuota la cache di WordPress e rigenera i thumbnail se necessario${NC}"
else
    echo -e "${GREEN}Analisi completata (DRY-RUN)${NC}"
    echo ""
    echo "Per applicare le modifiche, esegui:"
    echo "  ./update_db_references.sh false"
fi

echo ""
echo "Log completo salvato in: $LOG_FILE"
