#!/usr/bin/env python3
"""
Script per pulire un export SQL di WordPress rimuovendo i suffissi dimensionali
e -scaled dai riferimenti ai file media.

Uso:
    python3 clean_db_export.py input.sql output.sql [--dry-run]

Esempi:
    # Modalità DRY-RUN (mostra solo cosa verrebbe modificato)
    python3 clean_db_export.py database_export.sql cleaned.sql --dry-run

    # Applica le modifiche
    python3 clean_db_export.py database_export.sql cleaned.sql
"""

import re
import sys
import argparse
from pathlib import Path
from datetime import datetime


class SQLCleaner:
    """Pulisce i riferimenti a file media in un export SQL WordPress"""

    # Pattern per trovare file con suffissi dimensionali o -scaled
    # Esempi: image-300x200.jpg ✓, NoOtherLand-1280x720-1.jpg ✗ (termina con -1)
    # IMPORTANTE: Matcha solo se dimensioni/scaled sono IMMEDIATAMENTE prima dell'estensione
    # Così NON matcha file originali come "Banner-1280x720-1.jpg" (termina con -1, non dimensioni)
    PATTERNS = [
        # Pattern per dimensioni: devono essere immediatamente prima dell'estensione
        # Matcha: image-300x200.jpg, thumb-18x9.png
        # NON matcha: Banner-1280x720-1.jpg (c'è -1 dopo le dimensioni)
        (r'(-\d+x\d+)(\.(jpg|jpeg|png|gif|webp|bmp|tiff|svg|pdf|mp4|mov|avi))(?!\S)', r'\2'),
        # Pattern per -scaled: deve essere immediatamente prima dell'estensione
        (r'(-scaled)(\.(jpg|jpeg|png|gif|webp|bmp|tiff|svg|pdf))(?!\S)', r'\2'),
    ]

    def __init__(self, input_file, output_file, dry_run=False, verbose=True, uploads_dir=None):
        self.input_file = Path(input_file)
        self.output_file = Path(output_file)
        self.dry_run = dry_run
        self.verbose = verbose
        self.uploads_dir = Path(uploads_dir) if uploads_dir else None

        # Statistiche
        self.stats = {
            'total_lines': 0,
            'modified_lines': 0,
            'total_replacements': 0,
            'files_found': set(),  # Set di file originali trovati
            'files_in_2024_2025': set(),  # File con pattern 2024/MM/ o 2025/MM/
            'missing_files': set(),  # File mancanti sul filesystem
        }

        # Log delle modifiche
        self.modifications = []

    def log(self, message, level='info'):
        """Stampa un messaggio se verbose è attivo"""
        if self.verbose:
            colors = {
                'info': '\033[0;34m',    # Blu
                'success': '\033[0;32m', # Verde
                'warning': '\033[1;33m', # Giallo
                'error': '\033[0;31m',   # Rosso
                'reset': '\033[0m'       # Reset
            }
            color = colors.get(level, colors['reset'])
            reset = colors['reset']
            print(f"{color}{message}{reset}")

    def clean_line(self, line):
        """
        Pulisce una singola riga rimuovendo i suffissi dai riferimenti ai file

        Returns:
            tuple: (cleaned_line, num_replacements, examples)
        """
        cleaned = line
        total_replacements = 0
        examples = []

        # Cerca file con pattern 2024/MM/ o 2025/MM/
        year_pattern = r'(202[45]/\d{2}/[^\s"\'<>]+\.(jpg|jpeg|png|gif|webp|bmp|pdf|mp4))'
        year_matches = re.finditer(year_pattern, line, re.IGNORECASE)
        for match in year_matches:
            file_path = match.group(1)
            self.stats['files_in_2024_2025'].add(file_path)

        for pattern, replacement in self.PATTERNS:
            # Trova tutti i match prima di sostituire
            matches = re.finditer(pattern, cleaned, re.IGNORECASE)
            for match in matches:
                original = match.group(0)
                # Estrai il nome file completo per le statistiche
                # Cerca indietro fino a trovare uno spazio, virgoletta, o slash
                start_pos = max(0, match.start() - 100)
                context = line[start_pos:match.end()]
                file_match = re.search(r'[\s"\'/]([^\s"\'/<>]+' + re.escape(original) + ')', context)
                if file_match:
                    full_filename = file_match.group(1)
                    self.stats['files_found'].add(full_filename)
                    examples.append(full_filename)

            # Sostituisci tutti i match
            cleaned, count = re.subn(pattern, replacement, cleaned, flags=re.IGNORECASE)
            total_replacements += count

        return cleaned, total_replacements, examples

    def process(self):
        """Processa il file SQL e genera l'output pulito"""
        if not self.input_file.exists():
            self.log(f"Errore: File '{self.input_file}' non trovato", 'error')
            return False

        self.log("=" * 70, 'info')
        self.log("PULIZIA DATABASE SQL WORDPRESS", 'info')
        self.log("=" * 70, 'info')
        self.log(f"File input: {self.input_file}", 'info')
        self.log(f"File output: {self.output_file}", 'info')
        self.log(f"Modalità: {'DRY-RUN (solo analisi)' if self.dry_run else 'SCRITTURA'}",
                'warning' if not self.dry_run else 'info')
        self.log("", 'info')

        # Apri i file
        try:
            with open(self.input_file, 'r', encoding='utf-8', errors='ignore') as infile:
                # In modalità normale, apri anche il file di output
                outfile = None if self.dry_run else open(self.output_file, 'w', encoding='utf-8')

                try:
                    self.log("Processamento in corso...", 'info')
                    line_num = 0
                    last_progress = 0

                    for line in infile:
                        line_num += 1
                        self.stats['total_lines'] = line_num

                        # Mostra progresso ogni 10000 righe
                        if line_num % 10000 == 0:
                            progress = line_num // 10000
                            if progress != last_progress:
                                self.log(f"  Processate {line_num:,} righe...", 'info')
                                last_progress = progress

                        # Pulisci la riga
                        cleaned, replacements, examples = self.clean_line(line)

                        # Aggiorna statistiche
                        if replacements > 0:
                            self.stats['modified_lines'] += 1
                            self.stats['total_replacements'] += replacements

                            # Salva esempio di modifica (solo i primi 20)
                            if len(self.modifications) < 20:
                                self.modifications.append({
                                    'line_num': line_num,
                                    'original': line.strip()[:200],
                                    'cleaned': cleaned.strip()[:200],
                                    'replacements': replacements,
                                    'examples': examples[:3]  # Max 3 esempi per riga
                                })

                        # Scrivi l'output (se non in dry-run)
                        if not self.dry_run and outfile:
                            outfile.write(cleaned)

                finally:
                    if outfile:
                        outfile.close()

        except Exception as e:
            self.log(f"Errore durante il processamento: {e}", 'error')
            return False

        # Verifica file 2024/2025 se è stata specificata la directory uploads
        if self.uploads_dir:
            self._verify_files()

        # Mostra risultati
        self._print_results()

        return True

    def _verify_files(self):
        """Verifica che i file con pattern 2024/MM/ o 2025/MM/ esistano sul filesystem"""
        if not self.uploads_dir or not self.uploads_dir.exists():
            self.log(f"\nDirectory uploads '{self.uploads_dir}' non trovata, skip verifica file", 'warning')
            return

        self.log("\n" + "=" * 70, 'info')
        self.log("VERIFICA FILE 2024/2025", 'info')
        self.log("=" * 70, 'info')
        self.log(f"Directory uploads: {self.uploads_dir}", 'info')
        self.log(f"File con pattern 2024/MM/ o 2025/MM/ trovati nel DB: {len(self.stats['files_in_2024_2025']):,}", 'info')
        self.log("", 'info')

        # Verifica ogni file
        missing_count = 0
        checked_count = 0

        for file_path in sorted(self.stats['files_in_2024_2025']):
            full_path = self.uploads_dir / file_path
            checked_count += 1

            if not full_path.exists():
                self.stats['missing_files'].add(file_path)
                missing_count += 1

                # Mostra solo i primi 20 file mancanti
                if missing_count <= 20:
                    self.log(f"  ✗ Mancante: {file_path}", 'warning')

        if missing_count > 20:
            self.log(f"  ... e altri {missing_count - 20} file mancanti", 'warning')

        self.log("", 'info')
        if missing_count == 0:
            self.log(f"✓ Tutti i {checked_count:,} file verificati esistono sul filesystem", 'success')
        else:
            self.log(f"⚠ {missing_count:,} file su {checked_count:,} non trovati sul filesystem", 'warning')
            self.log(f"  Lista completa nel file di log", 'info')

    def _print_results(self):
        """Stampa i risultati del processamento"""
        self.log("", 'info')
        self.log("=" * 70, 'success')
        self.log("RISULTATI", 'success')
        self.log("=" * 70, 'success')
        self.log(f"Righe totali processate: {self.stats['total_lines']:,}", 'info')
        self.log(f"Righe modificate: {self.stats['modified_lines']:,}", 'info')
        self.log(f"Sostituzioni totali: {self.stats['total_replacements']:,}", 'info')
        self.log(f"File unici trovati: {len(self.stats['files_found']):,}", 'info')

        if self.uploads_dir:
            self.log(f"File 2024/2025 nel DB: {len(self.stats['files_in_2024_2025']):,}", 'info')
            self.log(f"File mancanti: {len(self.stats['missing_files']):,}", 'warning' if self.stats['missing_files'] else 'info')

        self.log("", 'info')

        if self.modifications:
            self.log("Esempi di modifiche (prime 20):", 'info')
            self.log("-" * 70, 'info')
            for i, mod in enumerate(self.modifications, 1):
                self.log(f"\n{i}. Riga {mod['line_num']} - {mod['replacements']} sostituzion{'e' if mod['replacements'] > 1 else 'i'}:", 'warning')
                if mod['examples']:
                    self.log(f"   File trovati: {', '.join(mod['examples'])}", 'info')
                self.log(f"   Prima:  {mod['original'][:100]}...", 'info')
                self.log(f"   Dopo:   {mod['cleaned'][:100]}...", 'success')

        self.log("", 'info')
        if self.dry_run:
            self.log("✓ Analisi completata (DRY-RUN)", 'success')
            self.log(f"  Per applicare le modifiche, esegui senza --dry-run", 'info')
        else:
            self.log(f"✓ File pulito salvato in: {self.output_file}", 'success')
            self.log(f"  Dimensione file: {self.output_file.stat().st_size:,} bytes", 'info')

        # Salva log dettagliato
        self._save_log()

    def _save_log(self):
        """Salva un log dettagliato delle modifiche"""
        log_file = self.output_file.parent / f"{self.output_file.stem}_cleaning_log.txt"

        with open(log_file, 'w', encoding='utf-8') as f:
            f.write(f"===== WordPress SQL Cleaning Log =====\n")
            f.write(f"Data: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n")
            f.write(f"Input: {self.input_file}\n")
            f.write(f"Output: {self.output_file}\n")
            f.write(f"Modalità: {'DRY-RUN' if self.dry_run else 'WRITE'}\n")
            f.write(f"\n")
            f.write(f"Statistiche:\n")
            f.write(f"  Righe totali: {self.stats['total_lines']:,}\n")
            f.write(f"  Righe modificate: {self.stats['modified_lines']:,}\n")
            f.write(f"  Sostituzioni totali: {self.stats['total_replacements']:,}\n")
            f.write(f"  File unici trovati: {len(self.stats['files_found']):,}\n")

            if self.uploads_dir:
                f.write(f"  File 2024/2025 nel DB: {len(self.stats['files_in_2024_2025']):,}\n")
                f.write(f"  File mancanti: {len(self.stats['missing_files']):,}\n")

            f.write(f"\n")
            f.write(f"File trovati (primi 100):\n")
            for filename in sorted(list(self.stats['files_found']))[:100]:
                f.write(f"  - {filename}\n")

            if self.uploads_dir and self.stats['missing_files']:
                f.write(f"\n")
                f.write(f"File mancanti (tutti):\n")
                for filename in sorted(list(self.stats['missing_files'])):
                    f.write(f"  ✗ {filename}\n")

            f.write(f"\n")
            f.write(f"Esempi di modifiche:\n")
            for i, mod in enumerate(self.modifications, 1):
                f.write(f"\n{i}. Riga {mod['line_num']} - {mod['replacements']} sostituzioni\n")
                if mod['examples']:
                    f.write(f"   File: {', '.join(mod['examples'])}\n")
                f.write(f"   Prima: {mod['original']}\n")
                f.write(f"   Dopo:  {mod['cleaned']}\n")

        self.log(f"\n✓ Log dettagliato salvato in: {log_file}", 'info')


def main():
    parser = argparse.ArgumentParser(
        description='Pulisce un export SQL WordPress rimuovendo suffissi dimensionali dai file media',
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog='''
Esempi:
  # Analizza senza modificare (DRY-RUN)
  python3 clean_db_export.py database.sql cleaned.sql --dry-run

  # Applica le modifiche
  python3 clean_db_export.py database.sql cleaned.sql

  # Verifica file 2024/2025 esistenti
  python3 clean_db_export.py database.sql cleaned.sql --uploads-dir /path/to/wp-content/uploads

  # Modalità silenziosa
  python3 clean_db_export.py database.sql cleaned.sql --quiet

Pattern riconosciuti:
  - Dimensioni: -300x200, -150x150, -1024x768, etc.
  - Scaled: -scaled
  - Estensioni: .jpg, .jpeg, .png, .gif, .webp, .pdf, etc.

Esempi di trasformazioni:
  image-300x200.jpg    → image.jpg
  photo-150x150.png    → photo.png
  document-scaled.pdf  → document.pdf
  video-1920x1080.mp4  → video.mp4
        '''
    )

    parser.add_argument('input_file', help='File SQL di input')
    parser.add_argument('output_file', help='File SQL di output')
    parser.add_argument('--dry-run', action='store_true',
                       help='Modalità dry-run: analizza senza scrivere output')
    parser.add_argument('--quiet', action='store_true',
                       help='Modalità silenziosa: nessun output durante il processamento')
    parser.add_argument('--uploads-dir', type=str,
                       help='Directory uploads di WordPress per verificare file 2024/2025 esistenti')

    args = parser.parse_args()

    # Crea il cleaner ed esegui
    cleaner = SQLCleaner(
        args.input_file,
        args.output_file,
        dry_run=args.dry_run,
        verbose=not args.quiet,
        uploads_dir=args.uploads_dir
    )

    success = cleaner.process()
    sys.exit(0 if success else 1)


if __name__ == '__main__':
    main()
