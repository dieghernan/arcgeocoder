#' Geocode places by category in an area
#'
#' @description
#' Finds places that match one or more categories near a location or within a
#' bounding box.
#'
#' See [arc_categories] for a detailed explanation and available values.
#'
#' To obtain results, provide either a pair of coordinates, `x` and `y`, as a
#' search origin or a bounding box in `bbox` to define the search extent.
#'
#' You can supply both a search origin and a bounding box.
#'
#' @details
#' Bounding boxes can be located using online tools, such as
#' [Bounding Box Tool](https://boundingbox.klokantech.com/).
#'
#' For a full list of valid categories, see [arc_categories]. This function is
#' vectorized over `category`, which means it performs one independent call
#' to [arc_geo()] for each `category` value.
#'
#' `arc_geo_categories()` also understands a single string of categories
#' separated by commas (`"Cinema,Museum"`), which is treated internally as
#' `c("Cinema", "Museum")`.
#'
#' @param category A place or address type used to filter results. Multiple
#'   values can be supplied as a vector (for example,
#'   `c("Cinema", "Museum")`), which performs one call for each value.
#'   See **Details**.
#' @param limit Maximum number of results per query. The ArcGIS REST API limits
#'   a single request to 50 results.
#' @param bbox A numeric vector specifying a bounding box used to limit the
#'   search. It must contain **longitude** (`x`) and **latitude** (`y`) values
#'   in the form `c(xmin, ymin, xmax, ymax)`. See **Details**.
#' @param name An optional string containing the name or address to match.
#'
#' @inheritParams arc_geo lat long full_results verbose custom_query
#' @param x Longitude of the search origin in degrees, from -180 to 180.
#'   If you supply multiple values, only the first is used.
#' @param y Latitude of the search origin in degrees, from -90 to 90.
#'   If you supply multiple values, only the first is used.
#' @inheritDotParams arc_geo sourcecountry outsr langcode
#'
#' @returns
#' ```{r child = "man/chunks/out1.Rmd"}
#' ```
#'
#' The `q_category` column identifies the category for each row. The `q_x`
#' and `q_y` columns give the search origin and the `q_bbox_*` columns give
#' the bounding box.
#'
#' @inheritSection arc_reverse_geo `outsr`
#'
#' @seealso
#' - [arc_categories] lists supported values.
#' - [ArcGIS REST API category filtering](`r arcurl("filt")`) provides API
#'   details.
#'
#' @family geocoders
#'
#' @export
#' @encoding UTF-8
#'
#' @examplesIf arcgeocoder_check_access()
#' \donttest{
#' # Full workflow: gas stations near Carabanchel, Madrid.
#'
#' # Geocode Carabanchel.
#' carab <- arc_geo("Carabanchel, Madrid, Spain")
#'
#' # Extract the CRS.
#' carab_crs <- unique(carab$latestWkid)
#'
#' library(ggplot2)
#'
#' base_map <- ggplot(carab) +
#'   geom_point(aes(lon, lat), size = 5, color = "red") +
#'   geom_rect(aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax),
#'     fill = NA,
#'     color = "blue"
#'   ) +
#'   coord_sf(crs = carab_crs)
#'
#' # Example 1: Search near Carabanchel (not restricted).
#' ex1 <- arc_geo_categories("Gas Station",
#'   # Use Carabanchel as the search origin.
#'   x = carab$lon, y = carab$lat,
#'   limit = 50, full_results = TRUE
#' )
#'
#' # Reduce labels to the most common ones.
#' library(dplyr)
#'
#' labs <- ex1 |>
#'   count(ShortLabel) |>
#'   slice_max(n = 7, order_by = n) |>
#'   pull(ShortLabel)
#'
#' base_map +
#'   geom_point(data = ex1, aes(lon, lat, color = ShortLabel)) +
#'   scale_color_discrete(breaks = labs) +
#'   labs(
#'     title = "Example 1",
#'     subtitle = "Search near (points may be far away)"
#'   )
#'
#' # Example 2: Include part of the name for different results.
#' ex2 <- arc_geo_categories("Gas Station",
#'   # Match this name.
#'   name = "Repsol",
#'   # Use Carabanchel as the search origin.
#'   x = carab$lon, y = carab$lat,
#'   limit = 50, full_results = TRUE
#' )
#'
#' base_map +
#'   geom_point(data = ex2, aes(lon, lat, color = ShortLabel)) +
#'   labs(
#'     title = "Example 2",
#'     subtitle = "Search near with name"
#'   )
#'
#' # Example 3: Search within a bounding box.
#' ex3 <- arc_geo_categories("Gas Station",
#'   name = "Repsol",
#'   bbox = c(carab$xmin, carab$ymin, carab$xmax, carab$ymax),
#'   limit = 50, full_results = TRUE
#' )
#'
#' base_map +
#'   geom_point(data = ex3, aes(lon, lat, color = ShortLabel)) +
#'   labs(
#'     title = "Example 3",
#'     subtitle = "Search near with name and bounding box"
#'   )
#' }
arc_geo_categories <- function(
  category,
  x = NULL,
  y = NULL,
  bbox = NULL,
  name = NULL,
  lat = "lat",
  long = "lon",
  limit = 1,
  full_results = FALSE,
  verbose = FALSE,
  custom_query = list(),
  ...
) {
  # Validate the search origin.
  locs <- validate_location(x, y)

  # Validate the search extent.
  bbox <- validate_bbox(bbox)

  if (all(is.na(c(locs, bbox)))) {
    stop(
      "Provide both `x` and `y`, or provide ",
      "a valid `bbox`.",
      call. = FALSE
    )
  }

  cats <- category_values(category)
  base_tbl <- category_query_tbl(cats, locs, bbox)
  custom_query <- add_category_query_params(custom_query, locs, bbox)

  if (is.null(name)) {
    name <- ""
  }

  # Run one request per category.
  ncalls <- seq_len(nrow(base_tbl))
  api_res <- lapply(ncalls, function(x) {
    bs <- base_tbl[x, ]
    qry <- arc_geo(
      category = bs$q_category,
      address = name,
      lat = lat,
      long = long,
      limit = limit,
      full_results = full_results,
      return_addresses = TRUE,
      verbose = verbose,
      progressbar = FALSE,
      custom_query = custom_query,
      ...
    )
    if (all(is.na(qry[, c(2, 3)]))) {
      message(
        "The ArcGIS REST API returned no results for category: ",
        bs$q_category
      )
    }
    end <- dplyr::bind_cols(bs, qry)
    remove_query_col(end)
  })

  dplyr::bind_rows(api_res)
}

#' Validate the search origin for a category query
#'
#' @param x,y Numeric longitude and latitude in degrees.
#'
#' @returns
#' The first longitude and latitude clipped to their valid ranges or two missing
#' values if the pair is incomplete.
#'
#' @noRd
validate_location <- function(x = NULL, y = NULL) {
  if (is.null(x)) {
    x <- NA
  }
  if (is.null(y)) {
    y <- NA
  }
  # Return `NA` values if both coordinates are missing.
  if (all(is.na(x), is.na(y))) {
    return(missing_location())
  }

  # Return `NA` values with a message if either coordinate is missing.
  if (anyNA(c(x, y))) {
    return(missing_location(
      "Both `x` and `y` are required. The location was ignored."
    ))
  }

  # Validate coordinate types.
  if (!is.numeric(x) || !is.numeric(y)) {
    stop("`x` and `y` must both be numeric.", call. = FALSE)
  }

  # Use only the first coordinate pair.
  x <- x[1]
  y <- y[1]

  y_cap <- restrict_lat(y)
  x_cap <- restrict_lon(x)

  c(x_cap, y_cap)
}

#' Validate the search extent for a category query
#'
#' @param bbox Numeric bounds in `xmin`, `ymin`, `xmax`, `ymax` order.
#'
#' @returns
#' The first four bounds clipped to their valid ranges or four missing values
#' for an omitted, incomplete or invalid extent.
#'
#' @noRd
validate_bbox <- function(bbox = NULL) {
  if (is.null(bbox)) {
    return(missing_bbox())
  }

  # Return `NA` values with a message if any `bbox` value is missing.
  if (anyNA(bbox)) {
    return(missing_bbox("`bbox` contains `NA` values and was ignored."))
  }

  if (length(bbox) < 4) {
    return(missing_bbox(
      "`bbox` must contain at least four values and was ignored."
    ))
  }

  if (!is.numeric(bbox)) {
    return(missing_bbox("`bbox` must be numeric and was ignored."))
  }

  # Use only the first four `bbox` values.
  bbox <- bbox[1:4]

  xs <- bbox[c(1, 3)]
  xs_cap <- restrict_bbox_lon(xs)

  ys <- bbox[c(2, 4)]
  ys_cap <- restrict_bbox_lat(ys)

  c(xs_cap[1], ys_cap[1], xs_cap[2], ys_cap[2])
}
