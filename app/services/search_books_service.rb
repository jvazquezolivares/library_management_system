# SearchBooksService
#
# Encapsulates the book search logic used by BooksController#index.
# Returns an ActiveRecord::Relation so the controller can chain pagination
# (Kaminari) on top of the result without loading all records into memory.
#
# Inputs:
#   query (String) – the raw search string supplied by the client (?query=)
#
# Output: ActiveRecord::Relation<Book>
#   - Returns Book.all when query is blank (nil, empty string, or whitespace).
#   - Returns a filtered relation when query is present.
#
# Search behaviour:
#   - Case-insensitive substring match via PostgreSQL ILIKE.
#   - Matches against title, author, and genre fields simultaneously.
#   - Special characters (%, _, \) are escaped before interpolation to prevent
#     accidental wildcard expansion and SQL injection.
#
# Example:
#   books = SearchBooksService.call(params[:query])
#   render json: books.page(params[:page])
class SearchBooksService
  # Convenience class-level entry point.
  def self.call(query)
    new(query).call
  end

  def initialize(query)
    @query = query
  end

  def call
    # Return the full catalogue when no search term is provided.
    # `blank?` covers nil, "", and whitespace-only strings
    return Book.all if @query.blank?

    # --- Escape special ILIKE metacharacters ------------------------------
    # PostgreSQL ILIKE treats %, _, and \ as special:
    #   %  – matches any sequence of characters
    #   _  – matches any single character
    #   \  – escape character (must be escaped first to avoid double-escaping)
    # We escape \ first, then % and _, so the backslash we add for % and _
    # is not itself re-escaped in a subsequent pass.
    escaped = @query
                .gsub("\\", "\\\\\\\\") # \ → \\
                .gsub("%",  "\\%")       # % → \%
                .gsub("_",  "\\_")       # _ → \_

    # --- Case-insensitive substring search across three fields ------------
    # Using a named bind variable (:q) so the escaped value is passed once
    # and reused safely by ActiveRecord's parameterised query interface.
    Book.where(
      "title ILIKE :q OR author ILIKE :q OR genre ILIKE :q",
      q: "%#{escaped}%"
    )
  end
end
