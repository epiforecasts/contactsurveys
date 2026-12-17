#' Get citation from a DOI
#'
#' Fetches the citation of a Zenodo record in the requested style. It makes
#' the same requests as [zen4R::get_citation()], without its messages, and
#' errors when Zenodo answers either request with an error.
#'
#' @param doi A string, the Zenodo DOI or concept DOI.
#' @param style A string, the citation style. Default is "bibtex". Possible
#'   values are: "bibtex", "harvard-cite-them-right", "apa",
#'   "modern-language-association", "vancouver",
#'   "chicago-fullnote-bibliography", or "ieee".
#' @param verbose logical. Should messages during citation fetching print to
#'   the screen? Default is TRUE.
#'
#' @return A character string containing the citation in the requested style.
#'   For `"bibtex"` style, returns an object of class `"csbib"`. If Zenodo
#'   answers with an error instead of a citation, for example because its rate
#'   limit was reached, `get_citation()` errors rather than returning the error
#'   as if it were a citation.
#' @export
#' @examples
#' \donttest{
#' polymod_doi <- "https://doi.org/10.5281/zenodo.3874557"
#' get_citation(polymod_doi)
#' }
get_citation <- function(
  doi,
  style = c(
    "bibtex",
    "apa",
    "harvard-cite-them-right",
    "modern-language-association",
    "vancouver",
    "chicago-fullnote-bibliography",
    "ieee"
  ),
  verbose = TRUE
) {
  if (verbose) {
    cli::cli_progress_step(
      msg = "Fetching citation",
      msg_done = "Citation fetched!"
    )
  }

  style <- rlang::arg_match(style)

  # zen4R::get_citation() returns the error of the record request, and the
  # body of the citation request whatever its status, as if either were a
  # citation; doing both requests here lets each be checked
  record <- suppressMessages(fetch_record(doi))
  check_zenodo_request_succeeded(record, doi, call = rlang::current_env())
  response <- request_citation(record, style)
  check_citation_response(response, doi, call = rlang::current_env())
  doi_citation <- httr::content(response, as = "text", encoding = "UTF-8")

  # add nicer print method for bibtex citation
  if (style == "bibtex") {
    class(doi_citation) <- c("csbib", class(doi_citation))
  }
  doi_citation
}

#' Requests a citation of a Zenodo record
#'
#' The same request as `ZenodoRecord$getCitation()` in zen4R, which returns
#' only the body of the reply and so hides its status.
#'
#' @param record A `ZenodoRecord`, as [fetch_record()] returns it.
#' @param style A string, the citation style.
#' @return The [httr::response()] to the request.
#' @keywords internal
request_citation <- function(record, style) {
  accept <- if (style == "bibtex") {
    "application/x-bibtex" # nolint: nonportable_path_linter.
  } else {
    "text/x-bibliography" # nolint: nonportable_path_linter.
  }
  httr::GET(
    paste0(record$links$self, "?style=", style),
    httr::accept(accept)
  )
}

#' Print a csbib citation
#'
#' @param x A `"csbib"` object.
#' @param ... Additional arguments passed to methods.
#' @return Invisibly returns `x`.
#' @export
print.csbib <- function(x, ...) {
  cat(x, sep = "", "\n")
  invisible(x)
}
