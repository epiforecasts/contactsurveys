# Requests a citation of a Zenodo record

The same request as `ZenodoRecord$getCitation()` in zen4R, which returns
only the body of the reply and so hides its status.

## Usage

``` r
request_citation(record, style)
```

## Arguments

- record:

  A `ZenodoRecord`, as
  [`fetch_record()`](http://epiforecasts.io/contactsurveys/reference/fetch_record.md)
  returns it.

- style:

  A string, the citation style.

## Value

The [`httr::response()`](https://httr.r-lib.org/reference/response.html)
to the request.
