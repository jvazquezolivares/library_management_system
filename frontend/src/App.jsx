import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import { AuthProvider } from '@/context/AuthContext';
import RequireAuth from '@/components/RequireAuth';
import RequireRole from '@/components/RequireRole';
import AuthenticatedLayout from '@/components/AuthenticatedLayout';
import DashboardRedirect from '@/components/DashboardRedirect';
import LoginPage from '@/pages/LoginPage';
import RegisterPage from '@/pages/RegisterPage';
import BooksPage from '@/pages/BooksPage';
import BookDetailPage from '@/pages/BookDetailPage';
import EditBookPage from '@/pages/EditBookPage';
import CreateBookPage from '@/pages/CreateBookPage';
import MemberDashboardPage from '@/pages/MemberDashboardPage';
import LibrarianDashboardPage from '@/pages/LibrarianDashboardPage';

function App() {
  return (
    <BrowserRouter>
      <AuthProvider>
        <Routes>
          {/* Public routes */}
          <Route path="/login" element={<LoginPage />} />
          <Route path="/register" element={<RegisterPage />} />

          {/* Authenticated routes with Navbar */}
          <Route element={<RequireAuth />}>
            <Route element={<AuthenticatedLayout />}>
              {/* Any authenticated role */}
              <Route path="/books" element={<BooksPage />} />
              <Route path="/books/:id" element={<BookDetailPage />} />
              <Route path="/dashboard" element={<DashboardRedirect />} />

              {/* Member only */}
              <Route element={<RequireRole role="member" />}>
                <Route path="/dashboard/member" element={<MemberDashboardPage />} />
              </Route>

              {/* Librarian only */}
              <Route element={<RequireRole role="librarian" />}>
                <Route path="/dashboard/librarian" element={<LibrarianDashboardPage />} />
                <Route path="/books/new" element={<CreateBookPage />} />
                <Route path="/books/:id/edit" element={<EditBookPage />} />
              </Route>
            </Route>
          </Route>

          {/* Fallback */}
          <Route path="/" element={<Navigate to="/login" replace />} />
          <Route path="*" element={<Navigate to="/login" replace />} />
        </Routes>
      </AuthProvider>
    </BrowserRouter>
  );
}

export default App;
