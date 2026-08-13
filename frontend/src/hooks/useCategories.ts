/**
 * Custom hook for loading categories from the API
 */

import { useCallback, useEffect, useState } from "react";
import { Category } from "../types";
import { fetchCategories } from "../services/api";

export function useCategories() {
  const [categories, setCategories] = useState<Category[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const loadCategories = useCallback(async () => {
    setLoading(true);
    try {
      setCategories(await fetchCategories());
      setError(null);
    } catch (err) {
      console.error("Error fetching categories:", err);
      setError("Could not load categories.");
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadCategories();
  }, [loadCategories]);

  return { categories, loading, error, reloadCategories: loadCategories };
}
