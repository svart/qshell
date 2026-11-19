"""Return bounded LocalSearch filename matches as JSON for the launcher."""

import json
import os
import sys

import gi

gi.require_version("Tsparql", "3.0")
from gi.repository import Gio, GLib, Tsparql


QUERY = """
SELECT ?name ?url
       (EXISTS { GRAPH tracker:FileSystem { ?entry nie:interpretedAs/a nfo:Folder } } AS ?folder) {
  GRAPH tracker:FileSystem {
    ?entry a nfo:FileDataObject ; nfo:fileName ?name ; nie:url ?url .
    FILTER (STRSTARTS(STR(?url), "file:///"))
    FILTER (CONTAINS(LCASE(?name), LCASE(~needle)))
  }
}
ORDER BY DESC(LCASE(?name) = LCASE(~needle))
         DESC(STRSTARTS(LCASE(?name), LCASE(~needle))) LCASE(?name) ?url
LIMIT 100
"""


def search(needle):
    connection = Tsparql.SparqlConnection.bus_new("org.freedesktop.LocalSearch3")
    statement = connection.query_statement(QUERY)
    statement.bind_string("needle", needle)
    cursor = statement.execute()
    items = []
    while cursor.next():
        title, _ = cursor.get_string(0)
        url, _ = cursor.get_string(1)
        path = Gio.File.new_for_uri(url).get_path()
        if path is None:
            continue
        folder = cursor.get_boolean(2)
        items.append({
            "key": url,
            "title": title,
            "subtitle": os.path.dirname(path),
            "kind": "folder" if folder else "file",
            "icon": "folder" if folder else "text-x-generic",
            "path": path,
        })
    return items


if __name__ == "__main__":
    try:
        print(json.dumps(search(sys.argv[1])))
    except GLib.Error:
        sys.exit(1)
