import "@typespec/http";

using TypeSpec.Http;

namespace Tumpel;

@doc("Free text a list search matches, case-insensitive, as a substring of the fields the list names.")
@minLength(1)
@maxLength(200)
scalar SearchText extends string;

@doc("An opaque position in a list. Pass a page's `nextCursor` as `after` to read the page after it.")
@minLength(1)
@maxLength(1024)
scalar ListCursor extends string;

@doc("The most entries a list page holds; left out, 100.")
@minValue(1)
@maxValue(100)
scalar PageLimit extends int32;

enum CreatedListOrder {
  @doc("Newest first by creation time, then by ID.")
  CreatedDescending: "CreatedDescending",

  @doc("Oldest first by creation time, then by ID.")
  CreatedAscending: "CreatedAscending",
}

enum TimestampListOrder {
  @doc("Newest first by creation time, then by ID.")
  CreatedDescending: "CreatedDescending",

  @doc("Oldest first by creation time, then by ID.")
  CreatedAscending: "CreatedAscending",

  @doc("Most recently updated first, then by ID.")
  UpdatedDescending: "UpdatedDescending",

  @doc("Least recently updated first, then by ID.")
  UpdatedAscending: "UpdatedAscending",
}

enum NamedListOrder {
  @doc("Newest first by creation time, then by ID.")
  CreatedDescending: "CreatedDescending",

  @doc("Oldest first by creation time, then by ID.")
  CreatedAscending: "CreatedAscending",

  @doc("Most recently updated first, then by ID.")
  UpdatedDescending: "UpdatedDescending",

  @doc("Least recently updated first, then by ID.")
  UpdatedAscending: "UpdatedAscending",

  @doc("By name from A to Z, then by ID.")
  NameAscending: "NameAscending",

  @doc("By name from Z to A, then by ID.")
  NameDescending: "NameDescending",
}

enum HarnessListOrder {
  @doc("By harness from A to Z, then by version, newest first.")
  HarnessAscending: "HarnessAscending",

  @doc("By harness from Z to A, then by version, newest first.")
  HarnessDescending: "HarnessDescending",
}

@doc("""
  Search, order and cursor paging, as the query of an HTTP list. Each list names the fields `search`
  matches and the default `order`. A page holds at most `limit` entries, and its `nextCursor` reads
  the next page; null marks the last page. A cursor the list cannot read returns 400 and names
  `after`.
  """)
model ListQuery<Order> {
  @doc("Keep only the entries whose searched fields contain this text, case-insensitive.")
  @query
  search?: SearchText;

  @doc("The order of the list; each list names its default.")
  @query
  order?: Order;

  @query
  limit?: PageLimit;

  @doc("The `nextCursor` of the previous page; left out, the list starts at its first entry.")
  @query
  after?: ListCursor;
}

@doc("The query of a list that can count its matches; see ListQuery.")
model CountedListQuery<Order> {
  ...ListQuery<Order>;

  @doc("Whether the page carries its total. False when left out.")
  @query
  withTotal?: boolean;
}

@doc("Search, order and cursor paging, as a Tenant API list input carries them; see ListQuery.")
model ListWindow<Order> {
  search?: SearchText;
  order?: Order;
  limit?: PageLimit;
  after?: ListCursor;
}

@doc("The Tenant API list input of a list that can count its matches; see CountedListQuery.")
model CountedListWindow<Order> {
  ...ListWindow<Order>;
  withTotal?: boolean;
}

@doc("One page of a list in the order it was asked for.")
model ListPage<Item, Cursor = ListCursor> {
  @maxItems(100)
  items: Item[];

  @doc("The cursor for the next page; null on the last page.")
  nextCursor: Cursor | null;
}

@doc("How many entries a counted list holds.")
model ListTotal {
  @doc("The number of entries that match the search and the filters across all pages. Left out unless withTotal is true. Older servers omit it.")
  @minValue(0)
  total?: int64;
}

@doc("One page of a list that can count its matches.")
model CountedListPage<Item> {
  ...ListPage<Item>;
  ...ListTotal;
}
