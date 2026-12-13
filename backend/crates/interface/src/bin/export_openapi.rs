//! Exports the OpenAPI 3.1 contract to stdout (feed `client/packages/api_client/openapi.json`).

#![forbid(unsafe_code)]

use lifeos_interface::openapi::ApiDoc;

fn main() {
    match ApiDoc::document().to_pretty_json() {
        Ok(json) => println!("{json}"),
        Err(error) => {
            eprintln!("failed to serialize the OpenAPI document: {error}");
            std::process::exit(1);
        }
    }
}
