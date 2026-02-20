import React from 'react';
import { MapPin, Navigation, PlusCircle, Share2, Compass } from 'lucide-react';

export const SpotLocationCard = () => {
  return (
    <div className="mx-2 mt-4 p-5 rounded-[2.5rem] bg-[#1a1f26] border border-white/5 shadow-2xl relative overflow-hidden font-sans">
      {/* Ambient Glow */}
      <div className="absolute top-0 right-0 w-64 h-64 bg-blue-600/10 blur-[80px] rounded-full pointer-events-none" />
      
      <div className="relative z-10">
        <div className="flex justify-between items-start mb-6">
            <div className="flex gap-4">
                <div className="w-14 h-14 rounded-2xl bg-blue-500/10 border border-blue-500/20 flex items-center justify-center shrink-0 shadow-[0_0_15px_rgba(59,130,246,0.15)]">
                    <MapPin size={24} className="text-blue-400" />
                </div>
                <div>
                    <div className="flex items-center gap-2 mb-1">
                         <span className="px-2 py-0.5 rounded-md bg-white/5 border border-white/5 text-[10px] font-bold text-slate-400 uppercase tracking-wide">
                            Jezioro
                         </span>
                         <span className="flex items-center gap-1 text-[10px] font-bold text-emerald-400">
                            <Compass size={10} /> 33.9 km
                         </span>
                    </div>
                    <h2 className="text-2xl font-bold text-white tracking-tight leading-tight">
                        Jezioro Zegrzyńskie
                    </h2>
                    <p className="text-slate-500 text-xs font-medium mt-1">
                        Mazowieckie, Polska
                    </p>
                </div>
            </div>
            <button className="p-3 rounded-xl bg-white/5 hover:bg-white/10 border border-white/5 text-slate-400 hover:text-white transition-colors">
                <Share2 size={18} />
            </button>
        </div>

        <div className="grid grid-cols-2 gap-3">
          <button className="bg-blue-600 hover:bg-blue-500 text-white py-3.5 px-4 rounded-xl font-bold text-sm flex items-center justify-center gap-2 transition-all shadow-lg shadow-blue-900/20 border border-blue-500/50">
            <Navigation size={16} />
            Nawiguj
          </button>
          <button className="bg-[#232930] hover:bg-[#2a303c] text-slate-300 hover:text-white py-3.5 px-4 rounded-xl font-bold text-sm flex items-center justify-center gap-2 transition-all border border-white/5 shadow-lg">
            <PlusCircle size={16} className="text-emerald-400" />
            Dodaj wpis
          </button>
        </div>
      </div>
    </div>
  );
};
