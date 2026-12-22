library(DT)
source("preview_helpers.R")

presentation_table <- function(selected_category) {
  
  catalogue <- read.csv(
    "data/presentations.csv",
    fileEncoding = "UTF-8"
  )
  
  selected <- subset(
    catalogue,
    category == selected_category
  )
  
  selected$download <- sprintf(
    '<a href="%s" class="download-btn" download>Download</a>',
    htmltools::htmlEscape(
      selected$download_link,
      attribute = TRUE
    )
  )
  
  display_table <- data.frame(
    "Cover" = thumbnail_buttons(selected),
    "Presentation Title" = selected$title,
    "Format" = selected$format,
    "Size (MiB)" = selected$size_mb,
    "Preview" = preview_buttons(selected),
    "Download" = selected$download,
    check.names = FALSE
  )
  
  datatable(
    display_table,
    rownames = FALSE,
    escape = c(2, 3, 4),
    selection = "none",
    class = "stripe hover compact",
    options = list(
      pageLength = 15,
      lengthMenu = c(10, 15, 25, 50, 100),
      scrollX = TRUE,
      autoWidth = TRUE,
      searchHighlight = TRUE,
      order = list(list(1, "asc")),
      columnDefs = list(
        list(
          targets = c(0, 4, 5),
          orderable = FALSE,
          searchable = FALSE
        )
      )
    )
  )
}
