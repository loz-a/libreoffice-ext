#!/usr/bin/env bash
set -Eeuo pipefail

# Usage:
#   ./deploy.sh PROJECT_NAME [MAJOR|MINOR|PATCH]
# Examples:
#   ./deploy.sh Placeholders
#   ./deploy.sh "My Project" MINOR
#
# Place this script in the parent directory containing the project folders.

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PROFILE_DIR="${HOME}/.config/libreoffice/profiles/DutyGenerator"
PROFILE_URI="file://${PROFILE_DIR}"

PROJECT_NAME="${1:-}"
VERSION_PART="${2:-PATCH}"
VERSION_PART="${VERSION_PART^^}"

if [[ -z "${PROJECT_NAME}" ]]; then
    echo "Usage: $0 PROJECT_NAME [MAJOR|MINOR|PATCH]"
    exit 2
fi

case "${VERSION_PART}" in
    MAJOR|MINOR|PATCH) ;;
    *)
        echo "Error: version argument must be MAJOR, MINOR or PATCH."
        exit 2
        ;;
esac

PROJECT_DIR="${SCRIPT_DIR}/${PROJECT_NAME}"
DESCRIPTION_FILE="${PROJECT_DIR}/description.xml"
README_FILE="${PROJECT_DIR}/README_UK.txt"

for file in "${DESCRIPTION_FILE}" "${README_FILE}"; do
    [[ -f "${file}" ]] || { echo "Error: required file not found: ${file}"; exit 1; }
done

command -v zip >/dev/null 2>&1 || { echo "Error: 'zip' is not installed."; exit 1; }
command -v unopkg >/dev/null 2>&1 || { echo "Error: 'unopkg' was not found in PATH."; exit 1; }
command -v libreoffice >/dev/null 2>&1 || { echo "Error: 'libreoffice' was not found in PATH."; exit 1; }

# LibreOffice must be closed when its profile is being modified by unopkg.

CURRENT_VERSION="$(
    sed -nE 's/.*<version[[:space:]]+value="([0-9]+\.[0-9]+\.[0-9]+)".*/\1/p' "${DESCRIPTION_FILE}" | head -n1
)"
if [[ ! "${CURRENT_VERSION}" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]]; then
    echo "Error: could not read version X.Y.Z from ${DESCRIPTION_FILE}."
    exit 1
fi

IFS='.' read -r MAJOR MINOR PATCH <<< "${CURRENT_VERSION}"
case "${VERSION_PART}" in
    MAJOR) MAJOR=$((MAJOR + 1)); MINOR=0; PATCH=0 ;;
    MINOR) MINOR=$((MINOR + 1)); PATCH=0 ;;
    PATCH) PATCH=$((PATCH + 1)) ;;
esac
NEW_VERSION="${MAJOR}.${MINOR}.${PATCH}"

# Build a normalized archive name: lowercase, spaces -> hyphens, then _X.Y.Z.oxt.
PROJECT_SLUG="$(printf '%s' "${PROJECT_NAME}" | tr '[:upper:]' '[:lower:]' | sed -E 's/[[:space:]]+/-/g')"
ARCHIVE="${SCRIPT_DIR}/${PROJECT_SLUG}_${NEW_VERSION}.oxt"

echo "Project:      ${PROJECT_NAME}"
echo "Version:      ${CURRENT_VERSION} -> ${NEW_VERSION} (${VERSION_PART})"
echo "Archive name: $(basename "${ARCHIVE}")"

# Update version in description.xml and the first line of README_UK.txt.
sed -i -E \
    "s/(<version[[:space:]]+value=\")[0-9]+\.[0-9]+\.[0-9]+(\"[[:space:]]*\/>)/\1${NEW_VERSION}\2/" \
    "${DESCRIPTION_FILE}"

if ! grep -Eq '^[^0-9]*[0-9]+\.[0-9]+\.[0-9]+' "${README_FILE}"; then
    echo "Error: no semantic version found on line 1 of ${README_FILE}."
    exit 1
fi
sed -i -E "1s/[0-9]+\.[0-9]+\.[0-9]+/${NEW_VERSION}/" "${README_FILE}"

# Read the Extension ID from this project's description.xml.
EXTENSION_ID="$(
    sed -nE 's/.*<identifier[[:space:]]+value="([^"]+)".*/\1/p' "${DESCRIPTION_FILE}" | head -n1
)"
[[ -n "${EXTENSION_ID}" ]] || { echo "Error: could not read Extension ID from description.xml."; exit 1; }
echo "Extension ID: ${EXTENSION_ID}"

# Package the contents of the project directory, not the directory itself.
rm -f "${ARCHIVE}"
(
    cd "${PROJECT_DIR}"
    zip -r "${ARCHIVE}" . -x '*.DS_Store' '*/.DS_Store' >/dev/null
)
echo "Created: ${ARCHIVE}"

# Remove the currently installed version from the dedicated profile.
echo "Removing previous extension (if installed)..."
if unopkg remove "${EXTENSION_ID}" -env:UserInstallation="${PROFILE_URI}"; then
    echo "Previous extension removed."
else
    echo "Previous extension was not removed; it may not be installed. Continuing."
fi

# Install the freshly built OXT into the same dedicated profile.
echo "Installing new extension..."
unopkg add "${ARCHIVE}" -env:UserInstallation="${PROFILE_URI}"

# Start Calc as a detached desktop application, not attached to this terminal.
echo "Launching LibreOffice Calc with the DutyGenerator profile..."
nohup libreoffice -env:UserInstallation="${PROFILE_URI}" --calc \
    >/dev/null 2>&1 </dev/null &
disown

echo "Done. LibreOffice Calc is starting in the background."
