test_that("get_citation() works", {
  vcr::local_cassette("get-citation")
  polymod_doi <- "https://doi.org/10.5281/zenodo.3874557"
  polymod_citation <- get_citation(polymod_doi, verbose = FALSE)
  expect_type(polymod_citation, "character")
  expect_s3_class(polymod_citation, "csbib")
  expect_gt(nchar(polymod_citation), 1)
  expect_match(polymod_citation, "Zenodo", fixed = TRUE)
  expect_match(
    polymod_citation,
    "https://doi.org/10.5281/zenodo.3874557",
    fixed = TRUE
  )
  # verbosity works
  expect_message(get_citation(polymod_doi), "Citation fetched")

  # check error message for when invalid style used
  expect_snapshot(
    error = TRUE,
    get_citation(polymod_doi, style = "mystery", verbose = FALSE)
  )
})

# a stand-in for the record zen4R::get_zenodo() returns
fake_record <- list(
  links = list(self = "https://zenodo.org/api/records/3874557")
)

# a reply to the citation request, as httr returns it
citation_response <- function(body, status = 200L) {
  structure(
    list(
      url = "https://zenodo.org/api/records/3874557",
      status_code = status,
      headers = list(),
      content = charToRaw(body)
    ),
    class = "response"
  )
}

zenodo_exception <- function(status) {
  structure(
    list(message = "Too Many Requests", status = status),
    class = "ZenodoException"
  )
}

test_that("get_citation() errors when Zenodo returns an error for the record", {
  polymod_doi <- "https://doi.org/10.5281/zenodo.3874557"
  local_mocked_bindings(get_zenodo = function(...) zenodo_exception(429L))

  # a rate limit is worth retrying, so the error says so
  expect_error(
    get_citation(polymod_doi, verbose = FALSE),
    "Too Many Requests",
    class = "contactsurveys_transient_error"
  )

  # a missing record is not
  local_mocked_bindings(get_zenodo = function(...) zenodo_exception(404L))
  err <- expect_error(get_citation(polymod_doi, verbose = FALSE))
  expect_false(inherits(err, "contactsurveys_transient_error"))
})

test_that("get_citation() errors when the citation request is rate limited", {
  polymod_doi <- "https://doi.org/10.5281/zenodo.3874557"
  local_mocked_bindings(
    get_zenodo = function(...) fake_record,
    request_citation = function(...) {
      citation_response('{"message":"133 per 1 minute","status":429}', 429L)
    }
  )

  for (style in c("bibtex", "apa")) {
    expect_error(
      get_citation(polymod_doi, style = style, verbose = FALSE),
      "133 per 1 minute",
      class = "contactsurveys_transient_error"
    )
  }
})

test_that("get_citation() errors on an error page for every style", {
  polymod_doi <- "https://doi.org/10.5281/zenodo.3874557"
  gateway_page <- "<html><body><h1>502 Bad Gateway</h1></body></html>"
  local_mocked_bindings(
    get_zenodo = function(...) fake_record,
    request_citation = function(...) citation_response(gateway_page, 502L)
  )

  for (style in c("bibtex", "apa", "ieee")) {
    expect_error(
      get_citation(polymod_doi, style = style, verbose = FALSE),
      "Status: 502",
      class = "contactsurveys_transient_error"
    )
  }
})

test_that("get_citation() marks only retryable errors as transient", {
  polymod_doi <- "https://doi.org/10.5281/zenodo.3874557"
  local_mocked_bindings(
    get_zenodo = function(...) fake_record,
    request_citation = function(...) {
      citation_response('{"message":"Not found","status":404}', 404L)
    }
  )
  err <- expect_error(
    get_citation(polymod_doi, verbose = FALSE),
    "Not found"
  )
  expect_false(inherits(err, "contactsurveys_transient_error"))
})

test_that("get_citation() errors on an empty reply", {
  local_mocked_bindings(
    get_zenodo = function(...) fake_record,
    request_citation = function(...) citation_response("")
  )
  expect_error(
    get_citation("https://doi.org/10.5281/zenodo.3874557", verbose = FALSE),
    "did not return a citation"
  )
})

test_that("get_citation() returns the text of a non-bibtex citation", {
  local_mocked_bindings(
    get_zenodo = function(...) fake_record,
    request_citation = function(...) {
      citation_response("Mossong, J. (2020). POLYMOD social contact data.")
    }
  )
  citation <- get_citation(
    "https://doi.org/10.5281/zenodo.3874557",
    style = "apa",
    verbose = FALSE
  )
  expect_identical(
    citation,
    "Mossong, J. (2020). POLYMOD social contact data."
  )
})
