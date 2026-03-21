import { useState, useEffect, useCallback } from 'react';
import api from '@/api/axios';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card';
import { Badge } from '@/components/ui/badge';
import { Button } from '@/components/ui/button';
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '@/components/ui/table';
import { Loader2, BookOpen, Users, CalendarDays, AlertTriangle } from 'lucide-react';

function formatDate(dateString) {
  return new Date(dateString).toLocaleDateString('en-US', {
    month: 'short',
    day: 'numeric',
    year: 'numeric',
  });
}

export default function LibrarianDashboardPage() {
  const [stats, setStats] = useState(null);
  const [borrowings, setBorrowings] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [returningId, setReturningId] = useState(null);

  useEffect(() => {
    async function fetchData() {
      try {
        const [dashRes, borrowRes] = await Promise.all([
          api.get('/api/v1/dashboards/librarian'),
          api.get('/api/v1/borrowings'),
        ]);
        setStats(dashRes.data);
        setBorrowings(borrowRes.data.borrowings || []);
      } catch {
        setError('Failed to load dashboard. Please try again.');
      } finally {
        setLoading(false);
      }
    }
    fetchData();
  }, []);

  const handleReturn = useCallback(async (borrowingId) => {
    setReturningId(borrowingId);
    try {
      await api.patch(`/api/v1/borrowings/${borrowingId}/return`);
      setBorrowings((prev) => prev.filter((b) => b.id !== borrowingId));
      // Update stats after successful return
      setStats((prev) =>
        prev
          ? {
              ...prev,
              total_borrowed: prev.total_borrowed - 1,
            }
          : prev
      );
    } catch {
      setError('Failed to process return. Please try again.');
    } finally {
      setReturningId(null);
    }
  }, []);

  const activeBorrowings = borrowings.filter((b) => !b.returned_at);

  if (loading) {
    return (
      <div className="min-h-screen bg-background flex items-center justify-center">
        <Loader2 className="size-8 animate-spin text-muted-foreground" />
      </div>
    );
  }

  return (
    <div className="min-h-screen bg-background">
      <div className="mx-auto max-w-5xl px-4 py-8">
        <h1 className="text-2xl font-bold mb-6">Librarian Dashboard</h1>

        {error && (
          <p className="text-sm text-destructive text-center py-4 mb-4" role="alert">
            {error}
          </p>
        )}

        {/* Stats Cards */}
        {stats && (
          <div className="grid grid-cols-2 gap-4 sm:grid-cols-4 mb-8">
            <Card>
              <CardHeader>
                <CardTitle className="flex items-center gap-2 text-sm text-muted-foreground">
                  <BookOpen className="size-4" />
                  Total Books
                </CardTitle>
              </CardHeader>
              <CardContent>
                <p className="text-3xl font-bold">{stats.total_books}</p>
              </CardContent>
            </Card>

            <Card>
              <CardHeader>
                <CardTitle className="flex items-center gap-2 text-sm text-muted-foreground">
                  <Users className="size-4" />
                  Borrowed
                </CardTitle>
              </CardHeader>
              <CardContent>
                <p className="text-3xl font-bold">{stats.total_borrowed}</p>
              </CardContent>
            </Card>

            <Card>
              <CardHeader>
                <CardTitle className="flex items-center gap-2 text-sm text-muted-foreground">
                  <CalendarDays className="size-4" />
                  Due Today
                </CardTitle>
              </CardHeader>
              <CardContent>
                <p className="text-3xl font-bold">{stats.books_due_today}</p>
              </CardContent>
            </Card>

            <Card>
              <CardHeader>
                <CardTitle className="flex items-center gap-2 text-sm text-muted-foreground">
                  <AlertTriangle className="size-4" />
                  Overdue
                </CardTitle>
              </CardHeader>
              <CardContent>
                <p className="text-3xl font-bold text-destructive">
                  {stats.overdue_members.length}
                </p>
              </CardContent>
            </Card>
          </div>
        )}

        {/* Overdue Members Table */}
        {stats && stats.overdue_members.length > 0 && (
          <div className="mb-8">
            <h2 className="text-lg font-semibold mb-3">Overdue Members</h2>
            <Card>
              <CardContent className="p-0">
                <Table>
                  <TableHeader>
                    <TableRow>
                      <TableHead>Email</TableHead>
                      <TableHead className="text-right">Overdue Count</TableHead>
                    </TableRow>
                  </TableHeader>
                  <TableBody>
                    {stats.overdue_members.map((member) => (
                      <TableRow key={member.id}>
                        <TableCell>{member.email}</TableCell>
                        <TableCell className="text-right">
                          <Badge variant="destructive">{member.overdue_count}</Badge>
                        </TableCell>
                      </TableRow>
                    ))}
                  </TableBody>
                </Table>
              </CardContent>
            </Card>
          </div>
        )}

        {/* Active Borrowings List */}
        <div>
          <h2 className="text-lg font-semibold mb-3">Active Borrowings</h2>
          {activeBorrowings.length === 0 ? (
            <div className="flex flex-col items-center justify-center py-12 text-muted-foreground">
              <BookOpen className="size-12 mb-3" />
              <p>No active borrowings.</p>
            </div>
          ) : (
            <div className="space-y-3">
              {activeBorrowings.map((borrowing) => (
                <Card key={borrowing.id}>
                  <CardContent className="flex items-center justify-between gap-4 p-4">
                    <div className="min-w-0 flex-1">
                      <p className="font-medium truncate">
                        {borrowing.book?.title || 'Unknown Book'}
                      </p>
                      <p className="text-sm text-muted-foreground truncate">
                        {borrowing.member_email || borrowing.member?.email || '—'}
                      </p>
                    </div>

                    <div className="flex items-center gap-3 shrink-0">
                      <div className="hidden sm:block text-sm text-muted-foreground">
                        Borrowed {formatDate(borrowing.borrowed_at)}
                      </div>
                      <div className="text-sm">
                        <span className="text-muted-foreground">Due </span>
                        <span className="font-medium">{formatDate(borrowing.due_at)}</span>
                      </div>
                      {borrowing.overdue && (
                        <Badge variant="destructive">Overdue</Badge>
                      )}
                      <Button
                        size="sm"
                        onClick={() => handleReturn(borrowing.id)}
                        disabled={returningId === borrowing.id}
                      >
                        {returningId === borrowing.id ? (
                          <Loader2 className="size-4 animate-spin" />
                        ) : (
                          'Return'
                        )}
                      </Button>
                    </div>
                  </CardContent>
                </Card>
              ))}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
