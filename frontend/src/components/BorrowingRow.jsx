import { Badge } from '@/components/ui/badge';
import { Card, CardContent } from '@/components/ui/card';
import { BookOpen, CalendarDays } from 'lucide-react';

function formatDate(dateString) {
  return new Date(dateString).toLocaleDateString('en-US', {
    month: 'short',
    day: 'numeric',
    year: 'numeric',
  });
}

export default function BorrowingRow({ borrowing }) {
  const { book, borrowed_at, due_at, overdue } = borrowing;

  return (
    <Card>
      <CardContent className="flex items-center justify-between gap-4 p-4">
        <div className="flex items-start gap-3 min-w-0">
          <BookOpen className="size-5 mt-0.5 shrink-0 text-muted-foreground" />
          <div className="min-w-0">
            <p className="font-medium leading-tight truncate">{book.title}</p>
            <p className="text-sm text-muted-foreground truncate">{book.author}</p>
          </div>
        </div>

        <div className="flex items-center gap-4 shrink-0">
          <div className="hidden sm:flex items-center gap-1.5 text-sm text-muted-foreground">
            <CalendarDays className="size-4" />
            <span>Borrowed {formatDate(borrowed_at)}</span>
          </div>

          <div className="text-sm text-right">
            <span className="text-muted-foreground">Due </span>
            <span className="font-medium">{formatDate(due_at)}</span>
          </div>

          {overdue && (
            <Badge variant="destructive">Overdue</Badge>
          )}
        </div>
      </CardContent>
    </Card>
  );
}
