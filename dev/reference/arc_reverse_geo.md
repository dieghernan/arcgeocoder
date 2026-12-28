# Reverse geocode coordinates with the ArcGIS REST API

Converts longitude and latitude values into addresses. Latitudes must be
in the range \\\left\[-90, 90 \right\]\\ and longitudes in the range
\\\left\[-180, 180 \right\]\\. Returns one row per coordinate pair.

## Usage

``` r
arc_reverse_geo(
  x,
  y,
  address = "address",
  full_results = FALSE,
  return_coords = TRUE,
  verbose = FALSE,
  progressbar = TRUE,
  outsr = NULL,
  langcode = NULL,
  featuretypes = NULL,
  locationtype = NULL,
  custom_query = list()
)
```

## Arguments

- x:

  A numeric vector of longitude values in the range \\\left\[-180, 180
  \right\]\\.

- y:

  A numeric vector of latitude values in the range \\\left\[-90, 90
  \right\]\\.

- address:

  Name of the address column in the output. The default is `"address"`.

- full_results:

  A logical value indicating whether to return all available API fields.
  By default, the result contains the input coordinates (`x` and `y`)
  and the address.

- return_coords:

  A logical value indicating whether to return the input coordinates
  with the results.

- verbose:

  A logical value indicating whether to display API request details.

- progressbar:

  A logical value indicating whether to display a progress bar for
  multiple queries.

- outsr:

  Spatial reference of the output coordinates. The default is `NULL`,
  which uses the service default. See **Details** and
  [arc_spatial_references](https://dieghernan.github.io/arcgeocoder/dev/reference/arc_spatial_references.md).

- langcode:

  Language of the returned addresses.

- featuretypes:

  A character vector that limits the possible match types. The default
  is `NULL`, which does not filter by feature type. See **Details**.

- locationtype:

  Location represented by the output geometry when `featuretypes` is
  `"PointAddress"` or `"Subaddress"`. Valid values are `"rooftop"` and
  `"street"`. The default is `NULL`.

- custom_query:

  A named list with additional API parameters.

## Value

A [tibble](https://tibble.tidyverse.org/reference/tbl_df-class.html)
with one row per coordinate pair. If no match is found, the address is
`NA`.

Set `return_coords = FALSE` to omit the input coordinates (`x` and `y`).
With `full_results = TRUE`, `lon` and `lat` give the coordinates of the
matched feature in the output spatial reference.

See [ArcGIS REST API
output](https://developers.arcgis.com/rest/geocode/api-reference/geocoding-service-output.htm)
for field details.

## Details

See the [ArcGIS REST API
documentation](https://developers.arcgis.com/rest/geocode/api-reference/geocoding-reverse-geocode.htm)
for more information and valid values.

## `outsr`

The spatial reference can be specified as a well-known ID (WKID). If not
specified, the spatial reference of the output locations is the same as
that of the service (WGS 84, that is, WKID 4326).

See
[arc_spatial_references](https://dieghernan.github.io/arcgeocoder/dev/reference/arc_spatial_references.md)
for values and examples.

## `featuretypes`

See
[`vignette("feature-types", package = "arcgeocoder")`](https://dieghernan.github.io/arcgeocoder/dev/articles/feature-types.md)
for a detailed explanation of this argument.

This argument restricts the feature types returned by a reverse
geocoding request. Possible values are `"StreetInt"`,
`"DistanceMarker"`, `"StreetAddress"`, `"StreetName"`, `"POI"`,
`"Subaddress"`, `"PointAddress"`, `"Postal"` and `"Locality"`.

Supply multiple values as a character vector, for example,
`c("PointAddress", "StreetAddress")`.

## References

[ArcGIS REST API
`reverseGeocode`](https://developers.arcgis.com/rest/geocode/api-reference/geocoding-reverse-geocode.htm).

## See also

Geocoding and reverse geocoding functions:
[`arc_geo()`](https://dieghernan.github.io/arcgeocoder/dev/reference/arc_geo.md),
[`arc_geo_categories()`](https://dieghernan.github.io/arcgeocoder/dev/reference/arc_geo_categories.md),
[`arc_geo_multi()`](https://dieghernan.github.io/arcgeocoder/dev/reference/arc_geo_multi.md)

## Examples

``` r
# \donttest{
arc_reverse_geo(x = -73.98586, y = 40.75728)
#> # A tibble: 1 × 3
#>       x     y address                                    
#>   <dbl> <dbl> <chr>                                      
#> 1 -74.0  40.8 178-198 W 44th St, New York, NY, 10036, USA

# Several coordinate pairs.
arc_reverse_geo(x = c(-73.98586, -3.188375), y = c(40.75728, 55.95335))
#> 
  |                                                        
  |                                                  |   0%
  |                                                        
  |=========================                         |  50%
  |                                                        
  |==================================================| 100%
#> # A tibble: 2 × 3
#>        x     y address                                                          
#>    <dbl> <dbl> <chr>                                                            
#> 1 -74.0   40.8 178-198 W 44th St, New York, NY, 10036, USA                      
#> 2  -3.19  56.0 Microsoft, 3 Waterloo Place, Canongate, Edinburgh, Midlothian, S…

# Use additional API options.
sev <- arc_reverse_geo(
  x = c(-73.98586, -3.188375),
  y = c(40.75728, 55.95335),
  # Restrict results to specific feature types.
  featuretypes = "POI,StreetInt",
  # Return results in this WKID.
  outsr = 102100,
  verbose = TRUE, full_results = TRUE
)
#> 
  |                                                        
  |                                                  |   0%
  |                                                        
  |=========================                         |  50%
#> Request endpoint: https://geocode.arcgis.com/arcgis/rest/services/World/GeocodeServer/reverseGeocode?
#> Request parameters:
#>    - location=-73.98586,40.75728
#>    - f=json
#>    - outSR=102100
#>    - featureTypes=POI,StreetInt
#> Encoded URL: https://geocode.arcgis.com/arcgis/rest/services/World/GeocodeServer/reverseGeocode?location=-73.98586,40.75728&f=json&outSR=102100&featureTypes=POI,StreetInt
#> 
  |                                                        
  |==================================================| 100%
#> Request endpoint: https://geocode.arcgis.com/arcgis/rest/services/World/GeocodeServer/reverseGeocode?
#> Request parameters:
#>    - location=-3.188375,55.95335
#>    - f=json
#>    - outSR=102100
#>    - featureTypes=POI,StreetInt
#> Encoded URL: https://geocode.arcgis.com/arcgis/rest/services/World/GeocodeServer/reverseGeocode?location=-3.188375,55.95335&f=json&outSR=102100&featureTypes=POI,StreetInt
#> 

dplyr::glimpse(sev)
#> Rows: 2
#> Columns: 39
#> $ x            <dbl> -73.985860, -3.188375
#> $ y            <dbl> 40.75728, 55.95335
#> $ address      <chr> "W 44th St & Broadway, New York, NY, 10036, USA", "Micros…
#> $ lat          <dbl> 4976603, 7549135
#> $ lon          <dbl> -8236060.8, -354915.4
#> $ Match_addr   <chr> "W 44th St & Broadway, New York, New York, 10036", "Micro…
#> $ LongLabel    <chr> "W 44th St & Broadway, New York, NY, 10036, USA", "Micros…
#> $ ShortLabel   <chr> "W 44th St & Broadway", "Microsoft"
#> $ Addr_type    <chr> "StreetInt", "POI"
#> $ Type         <chr> NA, "Consumer Electronics Store"
#> $ PlaceName    <chr> NA, "Microsoft"
#> $ AddNum       <chr> NA, "3"
#> $ Address      <chr> "W 44th St & Broadway", "3 Waterloo Place"
#> $ Block        <chr> NA, NA
#> $ Sector       <chr> NA, NA
#> $ Neighborhood <chr> "Midtown", "Canongate"
#> $ District     <chr> "Manhattan", NA
#> $ City         <chr> "New York", "Edinburgh"
#> $ MetroArea    <chr> NA, "Edinburgh"
#> $ Subregion    <chr> "New York County", "Midlothian"
#> $ Region       <chr> "New York", "Scotland"
#> $ RegionAbbr   <chr> "NY", "SCT"
#> $ Territory    <chr> NA, NA
#> $ Postal       <chr> "10036", "EH1 3EG"
#> $ PostalExt    <chr> "4011", NA
#> $ CntryName    <chr> "United States", "United Kingdom"
#> $ CountryCode  <chr> "USA", "GBR"
#> $ X            <dbl> -73.985793, -3.188259
#> $ Y            <dbl> 40.75726, 55.95335
#> $ InputX       <dbl> -73.985860, -3.188375
#> $ InputY       <dbl> 40.75728, 55.95335
#> $ StrucType    <chr> NA, NA
#> $ StrucDet     <chr> NA, NA
#> $ StrucType1   <chr> NA, NA
#> $ StrucType2   <chr> NA, NA
#> $ StrucDet1    <chr> NA, NA
#> $ StrucDet2    <chr> NA, NA
#> $ wkid         <int> 102100, 102100
#> $ latestWkid   <int> 3857, 3857
# }
```
