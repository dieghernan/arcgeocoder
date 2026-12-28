# General ----
#' Append named parameters to an ArcGIS request
#'
#' @param custom_query Named list of parameters. Vector values are joined with
#'   commas.
#' @param url Request URL with an existing query string.
#'
#' @returns
#' The URL with the parameters appended, or the original URL if the list is
#' empty or has missing or empty names.
#'
#' @noRd
add_custom_query <- function(custom_query = list(), url) {
  if (any(length(custom_query) == 0, isFALSE(is_named(custom_query)))) {
    return(url)
  }

  # Collapse vector values into query strings.
  custom_query <- lapply(custom_query, paste0, collapse = ",")

  opts <- paste0(names(custom_query), "=", custom_query, collapse = "&")

  end_url <- paste0(url, "&", opts)

  end_url
}

#' Check that every element has a name
#'
#' @param x Object whose names to check.
#'
#' @returns
#' `TRUE` if names exist and none are missing or empty, otherwise `FALSE`.
#'
#' @noRd
is_named <- function(x) {
  nm <- names(x)

  test_names <- c(is.null(nm), is.na(nm), !nzchar(nm))

  if (any(test_names)) {
    return(FALSE)
  }

  TRUE
}

#' Cap the number of candidates per request
#'
#' @param limit Requested number of candidates.
#'
#' @returns
#' The requested limit capped at 50, with a message if reduced.
#'
#' @noRd
restrict_arc_limit <- function(limit) {
  if (limit > 50) {
    message(paste0(
      "The ArcGIS REST API limits each request to 50 results.",
      " `limit` was reduced to 50."
    ))
    limit <- min(50, limit)
  }

  limit
}

#' Initialize progress reporting for a batch of requests
#'
#' @param progressbar Whether to display a progress bar.
#' @param total Number of requests.
#'
#' @returns
#' A list with the display flag, optional progress bar and sequence of indices.
#' The bar is shown only for multiple requests.
#'
#' @noRd
progress_control <- function(progressbar, total) {
  show_progress <- all(progressbar, total > 1)

  pb <- NULL
  if (show_progress) {
    pb <- txtProgressBar(min = 0, max = total, width = 50, style = 3)
  }

  list(show = show_progress, bar = pb, seq = seq_len(total))
}

#' Update the progress bar if visible
#'
#' @param progress List returned by `progress_control()`.
#' @param value Current progress bar position.
#'
#' @returns
#' The previous bar position invisibly or `NULL` if the bar is hidden.
#'
#' @noRd
tick_progress <- function(progress, value) {
  if (progress$show) {
    setTxtProgressBar(progress$bar, value)
  }
}

#' Close the progress bar if visible
#'
#' @param progress List returned by `progress_control()`.
#'
#' @returns
#' `NULL`, invisibly.
#'
#' @noRd
close_progress <- function(progress) {
  if (progress$show) {
    close(progress$bar)
  }
}

#' Apply a function to indexed inputs and close the progress bar on exit
#'
#' @param x Input vector or list.
#' @param progressbar Whether to display a progress bar for multiple inputs.
#' @param fun Function that takes an element and its one-based index.
#'
#' @returns
#' A list of results in input order.
#'
#' @noRd
map_with_progress <- function(x, progressbar, fun) {
  progress <- progress_control(progressbar, length(x))
  on.exit(close_progress(progress), add = TRUE)

  lapply(progress$seq, function(i) {
    tick_progress(progress, i)
    fun(x[[i]], i)
  })
}

#' Set parameters for an address search
#'
#' @param custom_query Named list of additional request parameters.
#' @param full_results Whether to override `outFields` with `"*"`.
#' @param sourcecountry Country filter for single-line searches.
#' @param outsr Output spatial reference.
#' @param langcode Language of the results.
#' @param category Place or address types to search for.
#' @param include_sourcecountry Whether to set `sourceCountry` from
#'   `sourcecountry`.
#'
#' @returns
#' The updated parameter list. A `NULL` argument removes the corresponding field
#' when assigned.
#'
#' @noRd
add_find_address_params <- function(
  custom_query,
  full_results = FALSE,
  sourcecountry = NULL,
  outsr = NULL,
  langcode = NULL,
  category = NULL,
  include_sourcecountry = TRUE
) {
  if (isTRUE(full_results)) {
    # Override any `outFields` parameter provided in `custom_query`.
    custom_query$outFields <- "*"
  }

  if (include_sourcecountry) {
    custom_query$sourceCountry <- sourcecountry
  }
  custom_query$outSR <- outsr
  custom_query$langCode <- langcode
  custom_query$category <- category

  custom_query
}

#' Set parameters for a reverse geocoding request
#'
#' @param custom_query Named list of additional request parameters.
#' @param outsr Output spatial reference.
#' @param langcode Language of the results.
#' @param featuretypes Feature types to consider.
#' @param locationtype Location to use for the matched feature.
#'
#' @returns
#' The updated parameter list. A `NULL` argument removes the corresponding
#' field.
#'
#' @noRd
add_reverse_params <- function(
  custom_query,
  outsr = NULL,
  langcode = NULL,
  featuretypes = NULL,
  locationtype = NULL
) {
  custom_query$outSR <- outsr
  custom_query$langCode <- langcode
  custom_query$featureTypes <- featuretypes
  custom_query$locationType <- locationtype

  custom_query
}

#' Replace out-of-range values with the nearest boundary
#'
#' @param x Numeric values to check.
#' @param min_value,max_value Lower and upper bounds.
#' @param message_text Message to display when the comparison detects a change.
#' @param use_identical Whether to compare with `identical()` instead of
#'   elementwise equality.
#'
#' @returns
#' A numeric vector bounded by `min_value` and `max_value`.
#'
#' @noRd
restrict_range <- function(
  x,
  min_value,
  max_value,
  message_text,
  use_identical = FALSE
) {
  capped <- pmax(pmin(x, max_value), min_value)

  has_changed <- !all(capped == x)
  if (use_identical) {
    has_changed <- !identical(capped, x)
  }

  if (has_changed) {
    message(message_text)
  }

  capped
}

#' Limit latitudes to the range from -90 to 90 degrees
#'
#' @param x Numeric latitudes in degrees.
#'
#' @returns
#' Latitudes with out-of-range values set to the nearest boundary.
#'
#' @noRd
restrict_lat <- function(x) {
  restrict_range(
    x,
    min_value = -90,
    max_value = 90,
    message_text = paste0(
      "Latitude values outside [-90, 90] were replaced with ",
      "the nearest boundary."
    ),
    use_identical = TRUE
  )
}

#' Limit longitudes to the range from -180 to 180 degrees
#'
#' @param x Numeric longitudes in degrees.
#'
#' @returns
#' Longitudes with out-of-range values set to the nearest boundary.
#'
#' @noRd
restrict_lon <- function(x) {
  restrict_range(
    x,
    min_value = -180,
    max_value = 180,
    message_text = paste0(
      "Longitude values outside [-180, 180] were replaced with ",
      "the nearest boundary."
    )
  )
}

#' Limit bounding box latitudes to the range from -90 to 90 degrees
#'
#' @param x Southern and northern bounds in degrees.
#'
#' @returns
#' Latitude bounds clipped to the nearest valid values.
#'
#' @noRd
restrict_bbox_lat <- function(x) {
  restrict_range(
    x,
    min_value = -90,
    max_value = 90,
    message_text = paste0(
      "`bbox` latitude values outside [-90, 90] were replaced with ",
      "the nearest boundary."
    )
  )
}

#' Limit bounding box longitudes to the range from -180 to 180 degrees
#'
#' @param x Western and eastern bounds in degrees.
#'
#' @returns
#' Longitude bounds clipped to the nearest valid values.
#'
#' @noRd
restrict_bbox_lon <- function(x) {
  restrict_range(
    x,
    min_value = -180,
    max_value = 180,
    message_text = paste0(
      "`bbox` longitude values outside [-180, 180] were replaced with ",
      "the nearest boundary."
    )
  )
}

#' Represent an omitted search origin
#'
#' @param message_text Optional message explaining why the origin was ignored.
#'
#' @returns
#' Two `NA` values for longitude and latitude.
#'
#' @noRd
missing_location <- function(message_text = NULL) {
  if (!is.null(message_text)) {
    message(message_text)
  }

  c(NA, NA)
}

#' Represent an omitted search extent
#'
#' @param message_text Optional message explaining why the extent was ignored.
#'
#' @returns
#' Four `NA` values for the bounding box coordinates.
#'
#' @noRd
missing_bbox <- function(message_text = NULL) {
  if (!is.null(message_text)) {
    message(message_text)
  }

  c(NA, NA, NA, NA)
}

#' Build the ArcGIS World Geocoding Service URL for an operation
#'
#' @param endpoint Operation name, such as `"reverseGeocode"`.
#'
#' @returns
#' A URL ending in `?` so query parameters can be appended.
#'
#' @noRd
arc_endpoint_url <- function(endpoint) {
  paste0(
    "https://geocode.arcgis.com/arcgis/rest/",
    "services/World/GeocodeServer/",
    endpoint,
    "?"
  )
}

#' Download an API response in binary mode
#'
#' @param url Encoded request URL.
#' @param destfile Destination file path.
#'
#' @returns
#' The download status code or `FALSE` on a warning or error.
#'
#' @noRd
arc_download_file <- function(url, destfile) {
  tryCatch(
    download.file(url, destfile = destfile, quiet = TRUE, mode = "wb"),
    warning = function(e) {
      FALSE
    },
    error = function(e) {
      FALSE
    }
  )
}

#' Display the endpoint, request parameters and encoded URL
#'
#' @param url Request URL with its query string.
#'
#' @returns
#' The invisible result of `message()`.
#'
#' @noRd
message_api_call <- function(url) {
  decomp <- unlist(strsplit(url, "?", fixed = TRUE))
  params <- unlist(strsplit(decomp[2], "&"))
  encoded_url <- URLencode(url)

  message(
    "Request endpoint: ",
    decomp[1],
    "?\nRequest parameters:\n",
    paste0("   - ", params, collapse = "\n"),
    "\nEncoded URL: ",
    encoded_url
  )
}

#' Select each requested column once in order of first appearance
#'
#' @param x Data frame or tibble.
#' @param cols Column names or positions to select.
#'
#' @returns
#' The input table restricted to the distinct selections.
#'
#' @noRd
select_unique_cols <- function(x, cols) {
  x[, unique(cols), drop = FALSE]
}

#' Replace empty strings with missing values
#'
#' @param x Vector or data frame to process.
#'
#' @returns
#' The input with empty strings in character vectors or columns replaced by
#' `NA`. Strings containing only spaces are preserved.
#'
#' @noRd
empty_strings_to_na <- function(x) {
  replace_empty <- function(value) {
    if (is.character(value)) {
      value[!is.na(value) & !nzchar(value)] <- NA_character_
    }
    value
  }

  if (is.data.frame(x)) {
    x[] <- lapply(x, replace_empty)
    return(x)
  }

  x <- replace_empty(x)
  x
}

#' Geocode distinct queries and restore the original input order
#'
#' @param key Unique queries to send to `arc_geo_single()`.
#' @param init_key Input table with a `query` column, including repeated
#'   queries.
#' @param lat,long Output column names for latitude and longitude.
#' @param limit Maximum number of matches per query.
#' @param full_results Whether to request all available fields.
#' @param return_addresses Whether to retain address fields in basic results.
#' @param verbose Whether to display request details.
#' @param custom_query Named list of additional API parameters.
#' @param singleline Whether to send each query as a single-line address.
#' @param progressbar Whether to display progress for multiple requests.
#'
#' @returns
#' A tibble of matches joined to `init_key` by `query`, with missing coordinates
#' for unmatched inputs and empty strings replaced by `NA`.
#'
#' @noRd
arc_geo_bulk <- function(
  key,
  init_key,
  lat,
  long,
  limit,
  full_results,
  return_addresses,
  verbose,
  custom_query,
  singleline,
  progressbar
) {
  all_res <- map_with_progress(key, progressbar, function(ad, i) {
    arc_geo_single(
      address = ad,
      lat,
      long,
      limit,
      full_results,
      return_addresses,
      verbose,
      custom_query,
      singleline = singleline
    )
  })

  all_res <- dplyr::bind_rows(all_res)
  all_res <- dplyr::left_join(init_key, all_res, by = "query")

  empty_strings_to_na(all_res)
}

#' Split category strings into individual search terms
#'
#' @param category Character vector of categories, optionally separated by
#'   commas.
#'
#' @returns
#' A character vector in input order, including repeated categories.
#'
#' @noRd
category_values <- function(category) {
  unlist(strsplit(paste0(category, collapse = ","), ","))
}

#' Record the search origin and extent for each category
#'
#' @param categories Character vector of individual categories.
#' @param locs Longitude and latitude of the search origin.
#' @param bbox Search extent in `xmin`, `ymin`, `xmax`, `ymax` order.
#'
#' @returns
#' A tibble with one row per category and `q_` prefixes on input fields.
#'
#' @noRd
category_query_tbl <- function(categories, locs, bbox) {
  dplyr::tibble(
    q_category = categories,
    q_x = locs[1],
    q_y = locs[2],
    q_bbox_xmin = bbox[1],
    q_bbox_ymin = bbox[2],
    q_bbox_xmax = bbox[3],
    q_bbox_ymax = bbox[4]
  )
}

#' Add a search origin and extent to a category request
#'
#' @param custom_query Named list of additional API parameters.
#' @param locs Longitude and latitude of the search origin.
#' @param bbox Search extent in `xmin`, `ymin`, `xmax`, `ymax` order.
#'
#' @returns
#' The parameter list with `location` and `searchExtent` set only for complete
#' coordinate sets.
#'
#' @noRd
add_category_query_params <- function(custom_query, locs, bbox) {
  if (!anyNA(locs)) {
    custom_query$location <- paste0(locs, collapse = ",")
  }

  if (!anyNA(bbox)) {
    custom_query$searchExtent <- paste0(bbox, collapse = ",")
  }

  custom_query
}

#' Remove the address query from category results
#'
#' @param x Table of category results.
#'
#' @returns
#' The input without the `query` column.
#'
#' @noRd
remove_query_col <- function(x) {
  x[, setdiff(names(x), "query")]
}

#' Rename columns that match a complete name pattern
#'
#' @param x Data frame or tibble.
#' @param old Pattern to match against the entire column name.
#' @param new Replacement name.
#'
#' @returns
#' The table with matching columns renamed.
#'
#' @noRd
rename_exact <- function(x, old, new) {
  names(x) <- gsub(paste0("^", old, "$"), new, names(x))
  x
}

#' Order columns for a forward geocoding result
#'
#' @param x Table of geocoding results.
#' @param colstokeep Required columns in output order.
#' @param full_results Whether to include all API fields.
#' @param return_addresses Whether to include address fields in basic results.
#'
#' @returns
#' Required names followed by all input names if either flag is set. The caller
#' removes duplicates.
#'
#' @noRd
geo_output_cols <- function(
  x,
  colstokeep,
  full_results = TRUE,
  return_addresses = TRUE
) {
  out_cols <- colstokeep

  if (return_addresses || full_results) {
    out_cols <- c(out_cols, names(x))
  }

  out_cols
}

#' Order columns for a reverse geocoding result
#'
#' @param x Table of reverse geocoding results.
#' @param colstokeep Required columns in output order.
#' @param full_results Whether to include all API fields.
#'
#' @returns
#' Required names followed by `lat`, `lon` and all input names for full results.
#' The caller removes duplicates.
#'
#' @noRd
reverse_output_cols <- function(x, colstokeep, full_results = FALSE) {
  out_cols <- colstokeep

  if (full_results) {
    out_cols <- c(out_cols, "lat", "lon", names(x))
  }

  out_cols
}

#' Build a structured query from one address
#'
#' @param row One-row table of named address components.
#'
#' @returns
#' A query string that omits missing components or `NA_character_` if all
#' components are missing.
#'
#' @noRd
multi_row_query <- function(row) {
  row <- row[, as.logical(!is.na(row)), drop = FALSE]

  if (ncol(row) == 0) {
    return(NA_character_)
  }

  row <- as.list(row)
  paste0(names(row), "=", row, collapse = "&")
}

# Specific ----
#' Flatten a reverse geocoding response
#'
#' @param x Parsed response with address and location fields.
#'
#' @returns
#' A tibble of coordinates and scalar address fields with the long label and
#' spatial reference when available.
#'
#' @noRd
unnest_reverse <- function(x) {
  x_add <- x$address
  lngths <- lengths(x_add)
  endobj <- dplyr::as_tibble(x_add[lngths == 1])

  x_loc <- x$location
  lngths_loc <- lengths(x_loc)
  endobj_loc <- dplyr::as_tibble(x_loc[lngths_loc == 1])
  names(endobj_loc) <- c("lon", "lat")

  # Use the ArcGIS address label when available.
  if ("LongLabel" %in% names(lngths)) {
    ad <- dplyr::as_tibble(x_add$LongLabel)[1, ]
    names(ad) <- "address"
    endobj_loc <- dplyr::bind_cols(endobj_loc, ad)
  }

  endobj_loc <- dplyr::bind_cols(endobj_loc, endobj)

  if ("spatialReference" %in% names(lngths_loc)) {
    bb <- dplyr::as_tibble(x_loc$spatialReference)
    endobj_loc <- dplyr::bind_cols(endobj_loc, bb)
  }

  endobj_loc
}

#' Flatten address candidates and their nested fields
#'
#' @param x Parsed response containing a `candidates` data frame.
#'
#' @returns
#' A tibble with one row per candidate and spatial reference fields when
#' available.
#'
#' @noRd
unnest_geo <- function(x) {
  # Extract candidates.
  x_cand <- x$candidates

  maybe_df <- vapply(x_cand, is.data.frame, FUN.VALUE = logical(1))
  # Extract scalar candidate fields first.
  endobj <- dplyr::as_tibble(x_cand[!maybe_df])

  unnes <- maybe_df[maybe_df]

  df_list <- lapply(names(unnes), function(y) {
    x_cand[, y]
  })

  unnested <- dplyr::bind_cols(df_list)
  endobj <- dplyr::bind_cols(endobj, unnested)

  if ("spatialReference" %in% names(x)) {
    bb <- dplyr::as_tibble(x$spatialReference)
    endobj <- dplyr::bind_cols(endobj, bb)
  }

  endobj
}

#' Rename the address field and select reverse geocoding columns
#'
#' @param x Flattened reverse geocoding result.
#' @param address Output name for the address column.
#' @param full_results Whether to keep all API fields.
#' @param colstokeep Required output names in display order.
#'
#' @returns
#' The selected columns with duplicate selections removed.
#'
#' @noRd
keep_names_rev <- function(
  x,
  address = "address",
  full_results = FALSE,
  colstokeep = address
) {
  names(x) <- gsub("address", address, names(x), fixed = TRUE)

  out_cols <- reverse_output_cols(x, colstokeep, full_results)
  out <- select_unique_cols(x, out_cols)

  out
}

#' Rename coordinates and select forward geocoding columns
#'
#' @param x Flattened geocoding result.
#' @param lat,lon Output names for latitude and longitude.
#' @param full_results Whether to keep all API fields.
#' @param return_addresses Whether to keep address fields in basic results.
#' @param colstokeep Required output names in display order.
#'
#' @returns
#' The selected columns with duplicate selections removed.
#'
#' @noRd
keep_names <- function(
  x,
  lat = "lat",
  lon = "lon",
  full_results = TRUE,
  return_addresses = TRUE,
  colstokeep = c("query", lat, lon)
) {
  x <- rename_exact(x, "lon", lon)
  x <- rename_exact(x, "lat", lat)

  out_cols <- geo_output_cols(x, colstokeep, full_results, return_addresses)
  out <- select_unique_cols(x, out_cols)

  out
}

#' Create a missing address for an unmatched location
#'
#' @param x One-row table of input coordinates.
#' @param address Output name for the address column.
#'
#' @returns
#' A one-column tibble containing `NA_character_`.
#'
#' @noRd
empty_tbl_rev <- function(x, address) {
  init_nm <- names(x)
  x <- dplyr::as_tibble(x)
  x$n <- NA_character_

  names(x) <- c(init_nm, address)

  # Keep only the address column.
  x <- x[, address]

  x
}

#' Keep the query when a search returns no candidates
#'
#' @param x Table of input queries.
#' @param lat,lon Output names for latitude and longitude.
#'
#' @returns
#' The input as a tibble with two missing numeric coordinate columns.
#'
#' @noRd
empty_tbl <- function(x, lat, lon) {
  init_nm <- names(x)
  x <- dplyr::as_tibble(x)
  x$lat <- NA_real_
  x$lon <- x$lat

  names(x) <- c(init_nm, lat, lon)

  x
}

#' Build an ArcGIS documentation URL for inline roxygen2 expressions
#'
#' @param x Topic code: `filt`, `out`, `cand`, `rev` or `over`.
#'
#' @returns
#' The URL of the selected topic or the documentation base URL for an unknown
#' code.
#'
#' @noRd
arcurl <- function(x) {
  base <- "https://developers.arcgis.com/rest/geocode/api-reference"

  entry <- switch(
    x,
    "filt" = "geocoding-category-filtering.htm",
    "out" = "geocoding-service-output.htm",
    "cand" = "geocoding-find-address-candidates.htm",
    "rev" = "geocoding-reverse-geocode.htm",
    "over" = "overview-world-geocoding-service.htm",
    NULL
  )

  paste0(c(base, entry), collapse = "/")
}
