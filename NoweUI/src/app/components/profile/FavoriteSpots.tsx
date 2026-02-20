import React from 'react';
import { MapPin } from 'lucide-react';

export const FavoriteSpots = () => {
  const spots = [
    { name: 'Kanał Żerański', count: 22 },
    { name: 'Wisła – Warszawa', count: 8 },
    { name: 'Jezioro Zegrzyńskie', count: 7 },
  ];

  return (
    <div className="mx-4 mt-6">
      <h3 className="text-white font-semibold mb-3 px-2">Ulubione miejscówki</h3>
      <div className="bg-[#1e293b]/50 backdrop-blur-sm rounded-3xl p-5 border border-white/5">
        <div className="flex flex-col gap-4">
          {spots.map((spot, index) => (
            <div key={index} className="flex items-center justify-between pb-4 border-b border-white/5 last:border-0 last:pb-0">
              <div className="flex items-center gap-3">
                 <div className="p-2 rounded-xl bg-blue-500/20 text-blue-400">
                    <MapPin size={18} />
                 </div>
                 <span className="text-slate-200 font-medium">{spot.name}</span>
              </div>
              <span className="text-slate-500 text-sm">{spot.count} sesji</span>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
};
