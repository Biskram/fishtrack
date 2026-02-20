import React from 'react';
import { Ruler, Weight } from 'lucide-react';

export const FishDex = () => {
  return (
    <div className="mx-4 mt-6 mb-24">
      <div className="px-2 mb-3">
        <h3 className="text-white font-semibold">FishDex (publiczne)</h3>
        <p className="text-slate-500 text-xs mt-1">Pokazujemy tylko zdjęcia udostępnione w społeczności.</p>
      </div>
      
      <div className="bg-[#1e293b]/50 backdrop-blur-sm rounded-3xl p-4 border border-white/5">
        <div className="flex justify-between items-start mb-4">
          <h4 className="text-white font-bold text-lg">Kleń • 1x</h4>
          
           <div className="flex gap-2">
            <div className="bg-black/30 px-3 py-1.5 rounded-xl flex items-center gap-1.5 border border-white/5">
              <span className="text-xs text-slate-300">67 cm</span>
            </div>
            <div className="bg-black/30 px-3 py-1.5 rounded-xl flex items-center gap-1.5 border border-white/5">
              <span className="text-xs text-slate-300">67.0 kg</span>
            </div>
          </div>
        </div>

        <div className="w-full aspect-video rounded-2xl overflow-hidden relative group">
           <img 
            src="https://images.unsplash.com/photo-1765464949998-93773ccb6cbf?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxmaXNoJTIwdW5kZXJ3YXRlciUyMGZyZXNod2F0ZXJ8ZW58MXx8fHwxNzY3NDY0NTk0fDA&ixlib=rb-4.1.0&q=80&w=1080&utm_source=figma&utm_medium=referral"
            alt="FishDex Entry"
            className="w-full h-full object-cover transition-transform duration-500 group-hover:scale-105"
          />
          <div className="absolute inset-0 bg-gradient-to-t from-black/50 to-transparent opacity-60" />
        </div>
      </div>
    </div>
  );
};
