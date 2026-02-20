import React from 'react';
import { ChevronLeft } from 'lucide-react';

export const SpotHeader = () => {
  return (
    <div className="flex justify-between items-center p-4 pt-12 bg-transparent text-white sticky top-0 z-40 backdrop-blur-md bg-[#0f172a]/80">
      <button className="p-2 hover:bg-white/10 rounded-full transition-colors">
        <ChevronLeft size={24} />
      </button>
      <h1 className="text-lg font-semibold tracking-wide">Jezioro Zegrzyńskie</h1>
      <div className="w-10" /> {/* Spacer for balance */}
    </div>
  );
};
