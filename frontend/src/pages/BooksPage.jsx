import { useState, useEffect, useCallback } from 'react';
import { Link } from 'react-router-dom';
import { useAuth } from '@/context/AuthContext';
import api from '@/api/axios';
import BookCard from '@/components/BookCard';
import SearchBar from '@/components/SearchBar';
import { Button } from '@/components/ui/button';
import { ChevronLeft, ChevronRight, Loader2, Plus } from 'lucide-react';

export default function BooksPage() {
  const { currentUser } = useAuth();
  const isLibrarian = currentUser?.user_type === 'librarian';
  const [books, setBooks] = useState([]);
  const [query, setQuery] = useState('');
  const [page, setPage] = useState(1);
  const [meta, setMeta] = useState({ current_page: 1, total_pages: 1, total_count: 0 });
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');

  const fetchBooks = useCallback(async (searchQuery, pageNum) => {
    setLoading(true);
    setError('');
    try {
      const response = await api.get('/api/v1/books', {
        params: { query: searchQuery, page: pageNum },
      });
      setBooks(response.data.books);
      setMeta(response.data.meta);
    } catch {
      setError('Failed to load books. Please try again.');
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchBooks(query, page);
  }, [query, page, fetchBooks]);

  function handleSearchChange(newQuery) {
    setQuery(newQuery);
    setPage(1);
  }

  function handlePrevPage() {
    if (page > 1) setPage(page - 1);
  }

  function handleNextPage() {
    if (page < meta.total_pages) setPage(page + 1);
  }

  return (
    <div className="min-h-screen bg-background">
      <div className="mx-auto max-w-6xl px-4 py-8">
        <div className="mb-6 space-y-4">
          <div className="flex items-center justify-between">
            <h1 className="text-2xl font-bold">Books</h1>
            {isLibrarian && (
              <Button asChild>
                <Link to="/books/new" className="inline-flex items-center">
                  <Plus className="size-4 mr-2" />
                  New Book
                </Link>
              </Button>
            )}
          </div>
          <SearchBar onChange={handleSearchChange} />
        </div>

        {error && (
          <p className="text-sm text-destructive text-center py-8" role="alert">
            {error}
          </p>
        )}

        {loading ? (
          <div className="flex items-center justify-center py-16">
            <Loader2 className="size-8 animate-spin text-muted-foreground" />
          </div>
        ) : books.length === 0 ? (
          <p className="text-center text-muted-foreground py-16">
            No books found.
          </p>
        ) : (
          <>
            <div className="grid grid-cols-2 gap-4 sm:grid-cols-3 md:grid-cols-4 lg:grid-cols-5">
              {books.map((book) => (
                <BookCard key={book.id} book={book} />
              ))}
            </div>

            {meta.total_pages > 1 && (
              <nav className="mt-8 flex items-center justify-center gap-2" aria-label="Pagination">
                <Button
                  variant="outline"
                  size="sm"
                  onClick={handlePrevPage}
                  disabled={page <= 1}
                  aria-label="Previous page"
                >
                  <ChevronLeft className="size-4" />
                  Previous
                </Button>

                <div className="flex items-center gap-1">
                  {generatePageNumbers(meta.current_page, meta.total_pages).map((p, i) =>
                    p === '...' ? (
                      <span key={`ellipsis-${i}`} className="px-2 text-muted-foreground">
                        …
                      </span>
                    ) : (
                      <Button
                        key={p}
                        variant={p === meta.current_page ? 'default' : 'outline'}
                        size="sm"
                        onClick={() => setPage(p)}
                        aria-label={`Page ${p}`}
                        aria-current={p === meta.current_page ? 'page' : undefined}
                      >
                        {p}
                      </Button>
                    )
                  )}
                </div>

                <Button
                  variant="outline"
                  size="sm"
                  onClick={handleNextPage}
                  disabled={page >= meta.total_pages}
                  aria-label="Next page"
                >
                  Next
                  <ChevronRight className="size-4" />
                </Button>
              </nav>
            )}
          </>
        )}
      </div>
    </div>
  );
}

function generatePageNumbers(current, total) {
  if (total <= 7) {
    return Array.from({ length: total }, (_, i) => i + 1);
  }

  const pages = new Set([1, total]);

  for (let i = Math.max(2, current - 1); i <= Math.min(total - 1, current + 1); i++) {
    pages.add(i);
  }

  const sorted = [...pages].sort((a, b) => a - b);
  const result = [];

  for (let i = 0; i < sorted.length; i++) {
    if (i > 0 && sorted[i] - sorted[i - 1] > 1) {
      result.push('...');
    }
    result.push(sorted[i]);
  }

  return result;
}
