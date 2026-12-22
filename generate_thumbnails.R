# Generate first-page JPEG covers using macOS's built-in sips utility.
# Run from the project directory after generating PDF previews.
source("preview_helpers.R")
catalogue <- read.csv("data/presentations.csv", fileEncoding = "UTF-8",
                      stringsAsFactors = FALSE)
files <- unique(catalogue$file_path)
sips <- Sys.which("sips")
if (!nzchar(sips)) stop("The macOS sips utility was not found.")
valid_jpeg <- function(path) {
  if (!file.exists(path) || is.na(file.info(path)$size) || file.info(path)$size < 4) return(FALSE)
  con <- file(path, "rb")
  on.exit(close(con))
  identical(readBin(con, "raw", 2), as.raw(c(255, 216)))
}
generate_thumbnail <- function(original) {
  src <- preview_path(original)
  dest <- thumbnail_path(original)
  if (!file.exists(src)) stop("PDF preview missing")
  if (valid_jpeg(dest) && file.info(dest)$mtime >= file.info(src)$mtime)
    return("Already current")
  temp <- tempfile("cover-", fileext = ".jpg")
  on.exit(unlink(temp), add = TRUE)
  args <- c("-s", "format", "jpeg", "-s", "formatOptions", "80",
            "-Z", "420", normalizePath(src, mustWork = TRUE), "--out", temp)
  result <- suppressWarnings(system2(sips, shQuote(args), stdout = TRUE,
                                      stderr = TRUE, timeout = 60))
  if (!valid_jpeg(temp)) stop(paste(result, collapse = " "))
  dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
  if (!file.copy(temp, dest, overwrite = TRUE)) stop("Cannot save cover")
  "Created"
}
if (!length(files)) stop("No catalogue entries found.")
status <- vapply(seq_along(files), function(i) {
  cat(sprintf("[%d/%d] %s\n", i, length(files), basename(files[i])))
  tryCatch(generate_thumbnail(files[i]), error = function(e) paste("Failed:", conditionMessage(e)))
}, character(1))
print(table(ifelse(startsWith(status, "Failed:"), "Failed", status)))
write.csv(data.frame(file_path = files, status = status),
          "data/thumbnail_log.csv", row.names = FALSE, fileEncoding = "UTF-8")
cat("Thumbnail generation finished. See data/thumbnail_log.csv.\n")
