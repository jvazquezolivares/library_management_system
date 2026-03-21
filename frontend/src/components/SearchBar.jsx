import { useRef, useCallback } from 'react';
import { Input } from '@/components/ui/input';
import { Search } from 'lucide-react';

export default function SearchBar({ onChange, placeholder = 'Search books…' }) {
  const timerRef = useRef(null);

  const handleChange = useCallback(
    (e) => {
      const newValue = e.target.value;

      if (timerRef.current) {
        clearTimeout(timerRef.current);
      }

      timerRef.current = setTimeout(() => {
        onChange(newValue);
      }, 400);
    },
    [onChange]
  );

  return (
    <div className="relative">
      <Search className="absolute left-3 top-1/2 -translate-y-1/2 size-4 text-muted-foreground" />
      <Input
        type="text"
        placeholder={placeholder}
        onChange={handleChange}
        className="pl-9"
        aria-label="Search books"
      />
    </div>
  );
}
