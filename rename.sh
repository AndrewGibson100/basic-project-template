#!/usr/bin/env bash
set -euo pipefail

# rename.sh - Converts the ProjectTemplate repo to a new project name.
# Usage: bash rename.sh <kebab-case-name>
# Example: bash rename.sh my-cool-app
#   -> PascalDot:    My.Cool.App
#   -> Underscored:  My_Cool_App
#   -> Kebab:        my-cool-app
#   -> Initials:     MCA

if [[ $# -ne 1 ]]; then
  echo "Usage: bash rename.sh <kebab-case-name>"
  echo "Example: bash rename.sh my-cool-app"
  exit 1
fi

KEBAB="$1"

# Validate: must be lowercase, may contain hyphens, no leading/trailing hyphens
if [[ ! "$KEBAB" =~ ^[a-z][a-z0-9]*(-[a-z0-9]+)*$ ]]; then
  echo "Error: Project name must be kebab-case (e.g., my-cool-app)"
  exit 1
fi

# Derive name variants
# my-cool-app -> My.Cool.App
PASCAL_DOT=$(echo "$KEBAB" | sed -E 's/(^|-)([a-z])/\.\U\2/g; s/^\.//')
# my-cool-app -> My_Cool_App
UNDERSCORED=$(echo "$PASCAL_DOT" | sed 's/\./_/g')
# my-cool-app -> MCA (first letter of each word)
INITIALS=$(echo "$KEBAB" | sed -E 's/(^|-)([a-z])/\U\2/g' | sed 's/[a-z]//g')

echo "Renaming ProjectTemplate -> $PASCAL_DOT"
echo "  PascalDot:   $PASCAL_DOT"
echo "  Underscored: $UNDERSCORED"
echo "  Kebab:       $KEBAB"
echo "  Initials:    $INITIALS"
echo ""

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# ─── Step 1: Replace content in files ───────────────────────────────────────

echo "Replacing file contents..."

# Find all text files (exclude .git, node_modules, bin, obj)
find "$SCRIPT_DIR" -type f \
  -not -path '*/.git/*' \
  -not -path '*/node_modules/*' \
  -not -path '*/bin/*' \
  -not -path '*/obj/*' \
  -not -path '*/rename.sh' \
  -not -name '*.png' -not -name '*.jpg' -not -name '*.ico' -not -name '*.woff*' \
  | while IFS= read -r file; do

  # Order matters: underscored first (most specific), then PascalDot, then kebab
  # 1. ProjectTemplate_ -> {Underscored}_ (Aspire Projects.* types)
  # 2. ProjectTemplate  -> {PascalDot}    (namespaces, csproj names, etc.)
  # 3. project-template -> {kebab}        (directory refs, env vars, URLs)
  # 4. >PT<             -> >{Initials}<   (navbar logo only)

  if grep -q 'ProjectTemplate\|project-template\|>PT<' "$file" 2>/dev/null; then
    sed -i \
      -e "s/ProjectTemplate_/${UNDERSCORED}_/g" \
      -e "s/ProjectTemplate/${PASCAL_DOT}/g" \
      -e "s/project-template/${KEBAB}/g" \
      -e "s/>PT</>$INITIALS</g" \
      "$file"
  fi
done

echo "Content replacement complete."

# ─── Step 2: Rename files ───────────────────────────────────────────────────

echo "Renaming files..."

# Rename files containing "ProjectTemplate" in their name
find "$SCRIPT_DIR" -type f -name '*ProjectTemplate*' \
  -not -path '*/.git/*' \
  -not -path '*/node_modules/*' \
  | sort -r \
  | while IFS= read -r file; do
  dir=$(dirname "$file")
  base=$(basename "$file")
  newbase=$(echo "$base" | sed "s/ProjectTemplate/${PASCAL_DOT}/g")
  if [[ "$base" != "$newbase" ]]; then
    mv "$file" "$dir/$newbase"
    echo "  File: $base -> $newbase"
  fi
done

# ─── Step 3: Rename directories (deepest first) ────────────────────────────

echo "Renaming directories..."

# Rename directories containing "ProjectTemplate" (deepest first via sort -r)
find "$SCRIPT_DIR" -type d -name '*ProjectTemplate*' \
  -not -path '*/.git/*' \
  -not -path '*/node_modules/*' \
  | sort -r \
  | while IFS= read -r dir; do
  parent=$(dirname "$dir")
  base=$(basename "$dir")
  newbase=$(echo "$base" | sed "s/ProjectTemplate/${PASCAL_DOT}/g")
  if [[ "$base" != "$newbase" ]]; then
    mv "$dir" "$parent/$newbase"
    echo "  Dir: $base -> $newbase"
  fi
done

# Rename directories containing "project-template"
find "$SCRIPT_DIR" -type d -name '*project-template*' \
  -not -path '*/.git/*' \
  -not -path '*/node_modules/*' \
  | sort -r \
  | while IFS= read -r dir; do
  parent=$(dirname "$dir")
  base=$(basename "$dir")
  newbase=$(echo "$base" | sed "s/project-template/${KEBAB}/g")
  if [[ "$base" != "$newbase" ]]; then
    mv "$dir" "$parent/$newbase"
    echo "  Dir: $base -> $newbase"
  fi
done

echo ""
echo "Done! Project renamed to: $PASCAL_DOT ($KEBAB)"
echo ""

# Self-destruct
rm -- "$0"
