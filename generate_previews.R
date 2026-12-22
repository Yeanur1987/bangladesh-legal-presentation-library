# Run from the project directory after installing LibreOffice.
# Original PowerPoint files are never modified.
source("preview_helpers.R")
catalogue <- read.csv("data/presentations.csv", fileEncoding = "UTF-8",
                      stringsAsFactors = FALSE)
files <- unique(catalogue$file_path[toupper(catalogue$format) %in% c("PPT", "PPTX")])
soffice <- Sys.which("soffice")
if (!nzchar(soffice) && file.exists("/Applications/LibreOffice.app/Contents/MacOS/soffice")) {
  soffice <- "/Applications/LibreOffice.app/Contents/MacOS/soffice"
}
if (!nzchar(soffice)) {
  stop("LibreOffice is not installed. Install it, then run this script again.")
}
valid_pdf <- function(path) {
  if (!file.exists(path) || is.na(file.info(path)$size) || file.info(path)$size < 5) return(FALSE)
  con <- file(path, "rb")
  on.exit(close(con))
  identical(readBin(con, "raw", 5L), charToRaw("%PDF-"))
}
generate_preview <- function(src) {
  if (!file.exists(src)) stop("Source not found")
  dest <- preview_path(src)
  if (valid_pdf(dest) && file.info(dest)$mtime >= file.info(src)$mtime)
    return("Already current")
  work <- tempfile("preview-")
  dir.create(work)
  on.exit(unlink(work, recursive = TRUE), add = TRUE)
  # A separate LibreOffice profile avoids using any existing open session.
  profile <- paste0("file://", file.path(work, "profile"))
  args <- c(paste0("-env:UserInstallation=", profile),
            "--headless", "--convert-to", "pdf:impress_pdf_Export",
            "--outdir", work, normalizePath(src, mustWork = TRUE))
  output <- suppressWarnings(system2(soffice, shQuote(args),
                                      stdout = TRUE, stderr = TRUE, timeout = 180))
  generated <- file.path(work, paste0(tools::file_path_sans_ext(basename(src)), ".pdf"))
  if (!valid_pdf(generated)) stop(paste(output, collapse = " "))
  dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
  if (!file.copy(generated, dest, overwrite = TRUE)) stop("Cannot save PDF")
  "Created"
}
if (!length(files)) stop("No PowerPoint files in the catalogue.")
status <- vapply(seq_along(files), function(i) {
  cat(sprintf("[%d/%d] %s\n", i, length(files), basename(files[i])))
  tryCatch(generate_preview(files[i]), error = function(e) paste("Failed:", conditionMessage(e)))
}, character(1))
print(table(ifelse(startsWith(status, "Failed:"), "Failed", status)))
write.csv(data.frame(file_path = files, status = status),
          "data/preview_log.csv", row.names = FALSE, fileEncoding = "UTF-8")
cat("Preview generation finished. See data/preview_log.csv.\n")
