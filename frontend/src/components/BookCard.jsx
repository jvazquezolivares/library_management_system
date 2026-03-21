import { Link } from 'react-router-dom';
import { Badge } from '@/components/ui/badge';
import { Card, CardContent } from '@/components/ui/card';
import { BookOpen } from 'lucide-react';

export default function BookCard({ book }) {
  const coverUrl = book.cover_url || `https://covers.openlibrary.org/b/isbn/${book.isbn}-M.jpg`;

  function handleImageError(e) {
    e.target.style.display = 'none';
    e.target.nextElementSibling.style.display = 'flex';
  }

  return (
    <Link to={`/books/${book.id}`} className="block focus:outline-none focus-visible:ring-2 focus-visible:ring-ring rounded-lg">
      <Card className="h-full overflow-hidden transition-shadow hover:shadow-md">
        <div className="relative aspect-[2/3] w-full overflow-hidden bg-muted">
          <img
            src={coverUrl}
            alt={`Cover of ${book.title}`}
            className="h-full w-full object-cover"
            onError={handleImageError}
          />
          <div className="hidden h-full w-full items-center justify-center bg-muted absolute inset-0">
            <BookOpen className="size-12 text-muted-foreground" />
          </div>
        </div>
        <CardContent className="p-4 space-y-1">
          <h3 className="font-semibold text-sm leading-tight line-clamp-2">{book.title}</h3>
          <p className="text-xs text-muted-foreground line-clamp-1">{book.author}</p>
          <div className="pt-1">
            <Badge variant={book.available_copies > 0 ? 'default' : 'destructive'}>
              {book.available_copies > 0
                ? `${book.available_copies} available`
                : 'Unavailable'}
            </Badge>
          </div>
        </CardContent>
      </Card>
    </Link>
  );
}
