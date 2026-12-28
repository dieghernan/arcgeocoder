#' Check access to the ArcGIS REST API
#'
#' @description
#' Checks access to the [ArcGIS REST API](`r arcurl("over")`) by reverse
#' geocoding the point `(0, 0)`. The check skips the request in noninteractive
#' \R sessions unless `NOT_CRAN` is set to `"true"`. Setting `NOT_CRAN` to
#' `"false"` skips the request in any session.
#'
#' @returns
#' A [logical][base::logical] value. The check returns `TRUE` if the service
#' returns an x-coordinate of zero and `FALSE` if the check is skipped or the
#' download fails.
#'
#' @keywords internal
#'
#' @export
#' @encoding UTF-8
#'
#' @examples
#' \donttest{
#' arcgeocoder_check_access()
#' }
arcgeocoder_check_access <- function() {
  if (on_cran()) {
    return(FALSE)
  }

  api <- arc_endpoint_url("reverseGeocode")

  # Compose the URL.
  url <- paste0(api, "location=0,0&f=json")
  destfile <- tempfile(fileext = ".json")

  api_res <- arc_api_call(url, destfile, TRUE)

  if (isFALSE(api_res)) {
    return(FALSE)
  }

  result_json <- jsonlite::fromJSON(destfile)

  result_json$location$x == 0
}

#' Send API queries with one retry
#'
#' @description
#' A wrapper around [utils::download.file()] that retries the request once after
#' a warning or error.
#'
#' @param url URL to download.
#' @param destfile Path where the downloaded file will be saved.
#' @param quiet A logical value indicating whether to suppress request details.
#' @param wait A function called with `1` before the retry. The default,
#'   `Sys.sleep`, pauses for one second.
#'
#' @returns
#' A [logical][base::logical] value, `TRUE` if the file was downloaded,
#' otherwise `FALSE`.
#'
#' @noRd
arc_api_call <- function(url, destfile, quiet, wait = Sys.sleep) {
  if (!quiet) {
    message_api_call(url)
  }

  url <- URLencode(url)

  dwn_res <- arc_download_file(url, destfile)

  if (isFALSE(dwn_res)) {
    if (isFALSE(quiet)) {
      message("The request failed. Retrying once.")
    }
    wait(1)

    dwn_res <- arc_download_file(url, destfile)
  }

  if (isFALSE(dwn_res)) {
    return(FALSE)
  }
  TRUE
}

#' Decide whether to skip network requests during CRAN checks
#'
#' @returns
#' If `NOT_CRAN` is unset or empty, returns `TRUE` in noninteractive sessions
#' and `FALSE` in interactive sessions. Otherwise, returns `FALSE` only if
#' `NOT_CRAN` converts to `TRUE` with `as.logical()`.
#'
#' @noRd
on_cran <- function() {
  env <- Sys.getenv("NOT_CRAN")
  if (identical(env, "")) {
    !interactive()
  } else {
    !isTRUE(as.logical(env))
  }
}
