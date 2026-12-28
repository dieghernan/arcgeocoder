# Check access to the ArcGIS REST API

Checks access to the [ArcGIS REST
API](https://developers.arcgis.com/rest/geocode/api-reference/overview-world-geocoding-service.htm)
by reverse geocoding the point `(0, 0)`. The check skips the request in
noninteractive R sessions unless `NOT_CRAN` is set to `"true"`. Setting
`NOT_CRAN` to `"false"` skips the request in any session.

## Usage

``` r
arcgeocoder_check_access()
```

## Value

A [logical](https://rdrr.io/r/base/logical.html) value. The check
returns `TRUE` if the service returns an x-coordinate of zero and
`FALSE` if the check is skipped or the download fails.

## Examples

``` r
# \donttest{
arcgeocoder_check_access()
#> [1] TRUE
# }
```
