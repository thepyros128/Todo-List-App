# Design — Mes listes

- Material 3, couleur de base teal `#00796B` ; accent ambre `#FFC107` (icône).
- Mode sombre : suit le réglage du téléphone.
- Police système (Roboto / Samsung One UI), tailles Material par défaut :
  titres de liste `titleMedium` gras, éléments `bodyLarge`, progression `bodyMedium`.
- Accueil : cartes arrondies, marge 12 px, titre + « X sur Y cochés » + barre de progression.
- Liste : lignes de 56 px min. ; case à gauche, texte, menu ⋮, poignée de déplacement à droite.
  Élément coché : barré et grisé, il reste à sa place.
- Barre d'ajout fixe en bas, bouton rond « + ».
- Langue de l'interface : français (LTR). Chaque texte (titre, élément, saisie)
  détecte son sens : l'hébreu s'affiche de droite à gauche.
- Confirmation avant toute suppression de liste ; « Annuler » 6 s après
  « Tout décocher » ou la suppression d'un élément.
