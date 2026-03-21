import { useState, useEffect } from 'react';
import { useParams, useNavigate, Link } from 'react-router-dom';
import { useAuth } from '@/context/AuthContext';
import api from '@/api/axios';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { Card, CardContent } from '@/components/ui/card';
import {
  AlertDialog,
  AlertDialogAction,
  AlertDialogCancel,
  AlertDialogContent,
  AlertDialogDescription,
  AlertDialogFooter,
  AlertDialogHeader,
  AlertDialogTitle,
  AlertDialogTrigger,
} from '@/components/ui/alert-dialog';
import {
  Tooltip,
  TooltipContent,
  TooltipProvider,
  TooltipTrigger,
} from '@/components/ui/tooltip';
import { ArrowLeft, BookOpen, Loader2, Pencil, Trash2 } from 'lucide-react';

export default function BookDetailPage() {
  const { id } = useParams();
  const navigate = useNavigate();
  const { currentUser } = useAuth();

  const [book, setBook] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [message, setMessage] = useState(null); // { type: 'success' | 'error', text: string }
  const [borrowing, setBorrowing] = useState(false);
  const [deleting, setDeleting] = useState(false);

  const isLibrarian = currentUser?.user_type === 'librarian';
  const isMember = currentUser?.user_type === 'member';

  useEffect(() => {
    async function fetchBook() {
      setLoading(true);
      setError('');
      try {
        const response = await api.get(`/api/v1/books/${id}`);
        setBook(response.data);
      } catch (err) {
        if (err.response?.status === 404) {
          setError('Book not found.');
        } else {
          setError('Failed to load book details.');
        }
      } finally {
        setLoading(false);
      }
    }
    fetchBook();
  }, [id]);

  const coverUrl = book ? (book.cover_url || `https://covers.openlibrary.org/b/isbn/${book.isbn}-M.jpg`) : '';

  function handleImageError(e) {
    e.target.style.display = 'none';
    e.target.nextElementSibling.style.display = 'flex';
  }

  async function handleBorrow() {
    setBorrowing(true);
    setMessage(null);
    try {
      await api.post('/api/v1/borrowings', { book_id: book.id });
      setBook((prev) => ({
        ...prev,
        available_copies: prev.available_copies - 1,
      }));
      setMessage({ type: 'success', text: 'Book borrowed successfully! Due in 14 days.' });
    } catch (err) {
      const msg =
        err.response?.data?.error ||
        err.response?.data?.errors?.base?.join(', ') ||
        'Failed to borrow book.';
      setMessage({ type: 'error', text: msg });
    } finally {
      setBorrowing(false);
    }
  }

  async function handleDelete() {
    setDeleting(true);
    setMessage(null);
    try {
      await api.delete(`/api/v1/books/${id}`);
      navigate('/books');
    } catch (err) {
      const msg =
        err.response?.data?.error ||
        'Failed to delete book.';
      setMessage({ type: 'error', text: msg });
    } finally {
      setDeleting(false);
    }
  }

  if (loading) {
    return (
      <div className="min-h-screen flex items-center justify-center">
        <Loader2 className="size-8 animate-spin text-muted-foreground" />
      </div>
    );
  }

  if (error) {
    return (
      <div className="min-h-screen flex flex-col items-center justify-center gap-4">
        <p className="text-destructive" role="alert">{error}</p>
        <Button variant="outline" asChild>
          <Link to="/books">
            <ArrowLeft className="size-4 mr-2" />
            Back to Books
          </Link>
        </Button>
      </div>
    );
  }

  const hasActiveBorrowings = book.available_copies < book.total_copies;

  return (
    <div className="min-h-screen bg-background">
      <div className="mx-auto max-w-4xl px-4 py-8">
        <Button variant="ghost" size="sm" asChild className="mb-6">
          <Link to="/books">
            <ArrowLeft className="size-4 mr-2" />
            Back to Books
          </Link>
        </Button>

        {message && (
          <div
            role="alert"
            className={`mb-4 rounded-md px-4 py-3 text-sm ${
              message.type === 'success'
                ? 'bg-green-50 text-green-800 border border-green-200'
                : 'bg-red-50 text-red-800 border border-red-200'
            }`}
          >
            {message.text}
          </div>
        )}

        <div className="grid gap-8 md:grid-cols-[280px_1fr]">
          {/* Cover image */}
          <Card className="overflow-hidden">
            <div className="relative aspect-[2/3] w-full bg-muted">
              <img
                src={coverUrl}
                alt={`Cover of ${book.title}`}
                className="h-full w-full object-cover"
                onError={handleImageError}
              />
              <div className="hidden h-full w-full items-center justify-center bg-muted absolute inset-0">
                <BookOpen className="size-16 text-muted-foreground" />
              </div>
            </div>
          </Card>

          {/* Book details */}
          <div className="space-y-6">
            <div>
              <h1 className="text-3xl font-bold">{book.title}</h1>
              <p className="mt-1 text-lg text-muted-foreground">by {book.author}</p>
            </div>

            <div className="flex flex-wrap gap-2">
              <Badge variant="secondary">{book.genre}</Badge>
              <Badge variant={book.available_copies > 0 ? 'default' : 'destructive'}>
                {book.available_copies > 0
                  ? `${book.available_copies} of ${book.total_copies} available`
                  : 'Unavailable'}
              </Badge>
            </div>

            <Card>
              <CardContent className="p-4 space-y-2 text-sm">
                <div className="flex justify-between">
                  <span className="text-muted-foreground">ISBN</span>
                  <span className="font-mono">{book.isbn}</span>
                </div>
                <div className="flex justify-between">
                  <span className="text-muted-foreground">Total Copies</span>
                  <span>{book.total_copies}</span>
                </div>
                <div className="flex justify-between">
                  <span className="text-muted-foreground">Available Copies</span>
                  <span>{book.available_copies}</span>
                </div>
              </CardContent>
            </Card>

            {/* Member actions */}
            {isMember && (
              <div>
                <Button
                  onClick={handleBorrow}
                  disabled={book.available_copies <= 0 || borrowing}
                  size="lg"
                >
                  {borrowing ? (
                    <>
                      <Loader2 className="size-4 mr-2 animate-spin" />
                      Borrowing…
                    </>
                  ) : book.available_copies > 0 ? (
                    'Borrow this Book'
                  ) : (
                    'No Copies Available'
                  )}
                </Button>
              </div>
            )}

            {/* Librarian actions */}
            {isLibrarian && (
              <div className="flex gap-3">
                <Button variant="outline" asChild>
                  <Link to={`/books/${book.id}/edit`}>
                    <Pencil className="size-4 mr-2" />
                    Edit
                  </Link>
                </Button>

                {hasActiveBorrowings ? (
                  <TooltipProvider>
                    <Tooltip>
                      <TooltipTrigger asChild>
                        <span tabIndex={0}>
                          <Button variant="destructive" disabled>
                            <Trash2 className="size-4 mr-2" />
                            Delete
                          </Button>
                        </span>
                      </TooltipTrigger>
                      <TooltipContent>
                        <p>Cannot delete — book has active borrowings</p>
                      </TooltipContent>
                    </Tooltip>
                  </TooltipProvider>
                ) : (
                  <AlertDialog>
                    <AlertDialogTrigger asChild>
                      <Button variant="destructive" disabled={deleting}>
                        <Trash2 className="size-4 mr-2" />
                        {deleting ? 'Deleting…' : 'Delete'}
                      </Button>
                    </AlertDialogTrigger>
                    <AlertDialogContent>
                      <AlertDialogHeader>
                        <AlertDialogTitle>Delete this book?</AlertDialogTitle>
                        <AlertDialogDescription>
                          This will permanently remove &quot;{book.title}&quot; from the catalog.
                          This action cannot be undone.
                        </AlertDialogDescription>
                      </AlertDialogHeader>
                      <AlertDialogFooter>
                        <AlertDialogCancel>Cancel</AlertDialogCancel>
                        <AlertDialogAction onClick={handleDelete}>
                          Delete
                        </AlertDialogAction>
                      </AlertDialogFooter>
                    </AlertDialogContent>
                  </AlertDialog>
                )}
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}
