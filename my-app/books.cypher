// Copyright (c) "Neo4j"
// Neo4j Sweden AB [http://neo4j.com]
//
// Books seed (sample data). Statements end with a semicolon at the end of a line.
// Use MERGE so reloading is safe and idempotent; bump // seed-version to force a reload.
// seed-version: 1
CREATE CONSTRAINT book_title IF NOT EXISTS FOR (b:Book) REQUIRE b.title IS UNIQUE;
CREATE CONSTRAINT author_name IF NOT EXISTS FOR (a:Author) REQUIRE a.name IS UNIQUE;
CREATE CONSTRAINT genre_name IF NOT EXISTS FOR (g:Genre) REQUIRE g.name IS UNIQUE;
UNWIND [
  {title: "Dune", published: 1965, pages: 412, rating: 4.3, genres: ["Sci-Fi"], authors: [{name: "Frank Herbert", role: "author"}]},
  {title: "Neuromancer", published: 1984, pages: 271, rating: 3.9, genres: ["Sci-Fi"], authors: [{name: "William Gibson", role: "author"}]},
  {title: "Good Omens", published: 1990, pages: 288, rating: 4.3, genres: ["Fantasy", "Comedy"], authors: [{name: "Terry Pratchett", role: "author"}, {name: "Neil Gaiman", role: "author"}]},
  {title: "The Hobbit", published: 1937, pages: 310, rating: 4.3, genres: ["Fantasy"], authors: [{name: "J. R. R. Tolkien", role: "author"}]},
  {title: "Emma", published: 1815, pages: 474, rating: 4.0, genres: ["Romance"], authors: [{name: "Jane Austen", role: "author"}]}
] AS b
MERGE (book:Book {title: b.title}) SET book.published = b.published, book.pages = b.pages, book.rating = b.rating
FOREACH (g IN b.genres | MERGE (ge:Genre {name: g}) MERGE (book)-[:IN_GENRE]->(ge))
FOREACH (a IN b.authors | MERGE (au:Author {name: a.name}) MERGE (au)-[r:WROTE]->(book) SET r.role = a.role);
