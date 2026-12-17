# Mes listes — notes pour Claude

App Flutter hors ligne, sans Firebase ni compte. Données : un JSON dans
SharedPreferences (clé `mes_listes_data_v1`). Ne jamais changer cette clé ni le
format sans migration (sinon l'utilisateur perd ses listes).

- Version publique : aucune liste préinstallée (paramètre `seeds` de ListsStore.load).
- `android/` est généré dans la CI puis adapté par `tool/patch_android.py`.
- Signature : APK compilé par la CI puis re-signé hors GitHub avec la clé release du propriétaire (jamais sur GitHub) ; toujours la même clé,
  sinon la mise à jour sur le téléphone échoue.
- Incrémenter `version:` dans pubspec.yaml à chaque nouvelle version.

## Leçons apprises
- Pas de SDK Android dans l'espace de travail cloud → compiler via GitHub Actions.
- Une session ne peut pas créer de dépôt GitHub → le propriétaire crée le dépôt vide, puis on le rattache.
