"""(0.74) Ta clé du menu de debug : une phrase à toi, qui ouvre le menu sur toutes les versions du jeu (web, Windows,
Android) et tous les jours, au lieu du mot de passe du jour.

    python tools/cle_debug.py

Le script te demande la phrase deux fois (rien ne s'affiche quand tu tapes), puis écrit reglages/cle-debug.txt :
un sel au hasard et une empreinte, JAMAIS la phrase. Le jeu la vérifie en refaisant le même calcul (lock.gd).
Majuscules, accents sur les E, espaces et tirets ne comptent pas (comme le mot de passe du jour).
Après : publier une version (le fichier part avec le jeu). Pour changer de phrase, relance le script.
Une phrase longue (au moins 12 caractères, plusieurs mots) : l'empreinte est publique avec le jeu."""
import getpass
import hashlib
import pathlib
import secrets
import sys

HERE = pathlib.Path(__file__).resolve().parent.parent
OUT = HERE / 'reglages' / 'cle-debug.txt'
ROUNDS = 200000                     # (about 0.2 s in the game: slow to guess)


def normal(phrase: str) -> str:
    t = phrase.strip().upper().replace(' ', '').replace('-', '')
    for a in 'ÉÈÊË':
        t = t.replace(a, 'E')
    return t


def proof(phrase: str, salt: str, rounds: int) -> str:
    h = hashlib.sha256((salt + normal(phrase)).encode('utf-8')).hexdigest()
    for _ in range(rounds - 1):
        h = hashlib.sha256(h.encode('utf-8')).hexdigest()
    return h


def fingerprint(phrase: str, salt: str, rounds: int) -> str:
    return hashlib.sha256(proof(phrase, salt, rounds).encode('utf-8')).hexdigest()


def main() -> int:
    a = getpass.getpass('Ta phrase pour le menu de debug : ')
    if len(normal(a)) < 12:
        print('Trop courte : au moins 12 caractères (sans compter les espaces). Rien n\'a changé.')
        return 1
    b = getpass.getpass('La même, encore une fois : ')
    if normal(a) != normal(b):
        print('Les deux ne sont pas pareilles. Rien n\'a changé.')
        return 1
    salt = secrets.token_hex(16)
    OUT.write_text('# Jungle Loop : la clé du menu de debug (tools/cle_debug.py). Pas la phrase : son sel et son\n'
                   '# empreinte. Le jeu refait le calcul (lock.gd) ; à publier avec le jeu.\n'
                   f'sel {salt}\ntours {ROUNDS}\nempreinte {fingerprint(a, salt, ROUNDS)}\n',
                   encoding='utf-8', newline='\n')
    print('Clé enregistrée dans reglages/cle-debug.txt. Elle marchera dans le jeu à la prochaine version publiée.')
    return 0


if __name__ == '__main__':
    sys.exit(main())
