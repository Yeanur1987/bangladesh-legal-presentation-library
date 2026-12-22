# One preview per original file, shared across all its categories.
preview_path <- function(path) {
  ifelse(tolower(tools::file_ext(path)) == "pdf", path,
         file.path("previews", basename(dirname(path)),
                   paste0(basename(path), ".pdf")))
}

# Match Git's NFC filenames on macOS and UTF-8 paths on deployed servers.
canonical_path <- function(path) {
  if (Sys.info()[["sysname"]] == "Darwin") {
    result <- iconv(enc2utf8(path), from = "UTF-8-MAC", to = "UTF-8")
    if (anyNA(result)) stop("Unable to normalize a Unicode filename.")
    return(result)
  }
  enc2utf8(path)
}

preview_url <- function(path) {
  path <- canonical_path(path)
  vapply(strsplit(path, "/", fixed = TRUE),
         function(parts) {
           # Quarto's local server preserves escaped URI-reserved punctuation.
           # Leave permitted path punctuation literal; escape query/fragment separators.
           encoded <- URLencode(parts, reserved = FALSE, repeated = TRUE)
           encoded <- gsub("#", "%23", encoded, fixed = TRUE)
           encoded <- gsub("?", "%3F", encoded, fixed = TRUE)
           paste(encoded, collapse = "/")
         },
         character(1))
}

preview_buttons <- function(catalogue) {
  paths <- preview_path(catalogue$file_path)
  available <- file.exists(paths)
  result <- rep('<span class="preview-unavailable">Not available yet</span>',
                length(paths))
  result[available] <- sprintf(
    '<a href="%s" class="preview-btn" target="_blank" rel="noopener" data-title="%s" data-download="%s" aria-haspopup="dialog">Preview PDF</a>',
    htmltools::htmlEscape(preview_url(paths[available]), attribute = TRUE),
    htmltools::htmlEscape(catalogue$title[available], attribute = TRUE),
    htmltools::htmlEscape(catalogue$download_link[available], attribute = TRUE)
  )
  result
}

# One cover image per unique original, reused across categories.
thumbnail_path <- function(path) {
  file.path("thumbnails", basename(dirname(path)), paste0(basename(path), ".jpg"))
}

thumbnail_buttons <- function(catalogue) {
  covers <- thumbnail_path(catalogue$file_path)
  pdfs <- preview_path(catalogue$file_path)
  ready <- file.exists(covers) & file.exists(pdfs)
  result <- rep('<span class="cover-placeholder" aria-label="Cover not available">—</span>', length(covers))
  result[ready] <- sprintf(
    '<a href="%s" class="preview-btn cover-link" target="_blank" rel="noopener" data-title="%s" data-download="%s" aria-haspopup="dialog" aria-label="%s"><img src="%s" class="cover-image" alt="" loading="lazy" decoding="async"></a>',
    htmltools::htmlEscape(preview_url(pdfs[ready]), attribute = TRUE),
    htmltools::htmlEscape(catalogue$title[ready], attribute = TRUE),
    htmltools::htmlEscape(catalogue$download_link[ready], attribute = TRUE),
    htmltools::htmlEscape(paste("Preview", catalogue$title[ready]), attribute = TRUE),
    htmltools::htmlEscape(preview_url(covers[ready]), attribute = TRUE)
  )
  result
}
