import { Link, useLocation } from 'react-router-dom';
import { useAuth } from '@/context/AuthContext';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { BookOpen, LogOut } from 'lucide-react';

export default function Navbar() {
  const { currentUser, logout } = useAuth();
  const location = useLocation();

  if (!currentUser) return null;

  const isMember = currentUser.user_type === 'member';
  const isLibrarian = currentUser.user_type === 'librarian';

  function isActive(path) {
    return location.pathname === path || location.pathname.startsWith(path + '/');
  }

  return (
    <nav className="border-b bg-background" aria-label="Main navigation">
      <div className="mx-auto max-w-6xl flex items-center justify-between px-4 h-14">
        <div className="flex items-center gap-6">
          <Link to="/books" className="flex items-center gap-2 font-semibold">
            <BookOpen className="size-5" />
            <span className="hidden sm:inline">Library</span>
          </Link>

          <div className="flex items-center gap-1">
            <Button
              variant={isActive('/books') ? 'secondary' : 'ghost'}
              size="sm"
              asChild
            >
              <Link to="/books">Books</Link>
            </Button>

            {isMember && (
              <Button
                variant={isActive('/dashboard/member') ? 'secondary' : 'ghost'}
                size="sm"
                asChild
              >
                <Link to="/dashboard/member">My Borrowings</Link>
              </Button>
            )}

            {isLibrarian && (
              <Button
                variant={isActive('/dashboard/librarian') ? 'secondary' : 'ghost'}
                size="sm"
                asChild
              >
                <Link to="/dashboard/librarian">Dashboard</Link>
              </Button>
            )}
          </div>
        </div>

        <div className="flex items-center gap-3">
          <span className="hidden sm:inline text-sm text-muted-foreground">
            {currentUser.email}
          </span>
          <Badge variant="outline" className="capitalize">
            {currentUser.user_type}
          </Badge>
          <Button variant="ghost" size="sm" onClick={logout} aria-label="Logout">
            <LogOut className="size-4" />
          </Button>
        </div>
      </div>
    </nav>
  );
}
