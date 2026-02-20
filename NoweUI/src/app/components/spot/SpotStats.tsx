import React from 'react';
import { Users, Fish } from 'lucide-react';

export const SpotStats = () => {
  return (
    <div className="mx-4 mt-6 grid grid-cols-2 gap-4">
      <div className="bg-[#1e293b]/50 backdrop-blur-sm rounded-3xl p-5 border border-white/5 flex flex-col justify-between h-28">
        <div className="flex items-center gap-2 text-slate-400 text-sm font-medium">
          <Users size={16} />
          <span>Wędkarzy (48h)</span>
        </div>
        <span className="text-3xl font-bold text-white">1</span>
      </div>

      <div className="bg-[#1e293b]/50 backdrop-blur-sm rounded-3xl p-5 border border-white/5 flex flex-col justify-between h-28">
        <div className="flex items-center gap-2 text-slate-400 text-sm font-medium">
          <Fish size={16} />
          <span>Ryby (7 dni)</span>
        </div>
        <span className="text-3xl font-bold text-white">3</span>
      </div>
    </div>
  );
};
