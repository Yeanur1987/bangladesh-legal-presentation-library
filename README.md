# Bangladesh Legal Presentation Library

An open digital catalogue of presentations on Bangladesh laws, land management, and public administration.

The Quarto source and downloadable materials are retained in this repository. The rendered site is in `docs/` and is intended for GitHub Pages.

## Update the catalogue

From the project directory, run `source("update_catalogue.R")`, `source("generate_previews.R")`, and `source("generate_thumbnails.R")` in R, then `quarto render --to html` in the terminal. LibreOffice is needed to generate PowerPoint previews, and macOS sips is used for thumbnail generation.

The presentation files are educational resources; check authoritative legal texts and amendments before relying on them.
