# Generate a catalogue from the downloadable files.
# Additional category memberships are stored separately in data/category_links.csv.
# Run from the project directory: source("update_catalogue.R")

categories <- c("mobile-court", "land-laws", "public-administration",
                "service-rules", "criminal-laws", "other-laws")

files <- list.files(
  path = "downloads",
  pattern = "\\.(ppt|pptx|pdf)$",
  recursive = TRUE,
  full.names = TRUE,
  ignore.case = TRUE
)

if (!length(files)) stop("No downloadable files found.")
if (any(!basename(dirname(files)) %in% categories)) {
  stop("A download file is outside the six recognized categories.")
}

# One primary record per physical file.
catalogue <- data.frame(
  title = trimws(gsub("_", " ", tools::file_path_sans_ext(basename(files)))),
  category = basename(dirname(files)),
  format = toupper(tools::file_ext(files)),
  size_mb = round(file.info(files)$size / 1024^2, 2),
  file_path = files,
  stringsAsFactors = FALSE
)

# Use the same URL encoding as the preview viewer.
source("preview_helpers.R")
catalogue$file_path <- canonical_path(catalogue$file_path)
catalogue$download_link <- preview_url(catalogue$file_path)
# Preserve full titles when a shortened filename is required by hosting limits.
if (file.exists("data/title_overrides.csv")) {
  overrides <- read.csv("data/title_overrides.csv", stringsAsFactors = FALSE,
                        fileEncoding = "UTF-8")
  idx <- match(catalogue$file_path, canonical_path(overrides$file_path))
  selected <- !is.na(idx)
  catalogue$title[selected] <- overrides$title[idx[selected]]
}


# Each mapping adds an existing file to one additional category.
# Both catalogue records keep the identical download path.
mapping_file <- "data/category_links.csv"
if (!file.exists(mapping_file)) stop("Missing data/category_links.csv")
links <- read.csv(mapping_file, stringsAsFactors = FALSE, fileEncoding = "UTF-8")
if (!all(c("file_path", "category") %in% names(links))) {
  stop("category_links.csv must contain file_path and category.")
}
if (anyNA(links$file_path) || anyNA(links$category) ||
    any(!links$category %in% categories)) {
  stop("Invalid category link.")
}

links$file_path <- canonical_path(links$file_path)

if (nrow(links)) {
  idx <- match(links$file_path, catalogue$file_path)
  # macOS can normalize Unicode filenames; match canonical paths if necessary.
  if (anyNA(idx)) {
    unresolved <- which(is.na(idx))
    canonical <- normalizePath(catalogue$file_path, winslash = "/", mustWork = TRUE)
    if (any(!file.exists(links$file_path[unresolved]))) {
      stop("Category link points to a missing file: ",
           paste(links$file_path[unresolved][!file.exists(links$file_path[unresolved])], collapse = "; "))
    }
    idx[unresolved] <- match(
      normalizePath(links$file_path[unresolved], winslash = "/", mustWork = TRUE),
      canonical
    )
  }
  if (anyNA(idx)) stop("Unresolved category links; check category_links.csv.")
  additional <- catalogue[idx, , drop = FALSE]
  additional$category <- links$category
  catalogue <- rbind(catalogue, additional)
}

# Never show the same file twice within the same category.
catalogue <- catalogue[!duplicated(catalogue[c("file_path", "category")]), ]
catalogue <- catalogue[order(catalogue$category, catalogue$title), ]
rownames(catalogue) <- NULL

dir.create("data", showWarnings = FALSE)
write.csv(catalogue, "data/presentations.csv", row.names = FALSE,
          fileEncoding = "UTF-8")

cat("Unique downloadable files:", length(unique(catalogue$file_path)), "\n")
cat("Category entries:", nrow(catalogue), "\n")
print(table(factor(catalogue$category, levels = categories)))
