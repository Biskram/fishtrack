import React from 'react';
import { Ruler, Weight } from 'lucide-react';
import { ImageWithFallback } from '../figma/ImageWithFallback';

export const RecordCard = () => {
  return (
    <div className="mx-4 mt-6">
      <h3 className="text-white font-semibold mb-3 px-2">Ogólny rekord</h3>
      <div className="bg-[#1e293b]/50 backdrop-blur-sm rounded-3xl p-4 border border-white/5 flex items-center gap-4">
        <div className="w-20 h-20 rounded-2xl overflow-hidden shrink-0">
          <img 
            src="https://images.unsplash.com/photo-1623340130253-62b52ff52b96?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxmaXNoJTIwY2F0Y2glMjBmcmVzaHdhdGVyfGVufDF8fHx8MTc2NzQ2NDU4MXww&ixlib=rb-4.1.0&q=80&w=1080&utm_source=figma&utm_medium=referral"
            alt="Record Fish"
            className="w-full h-full object-cover"
          />
        </div>
        
        <div className="flex-1">
          <h4 className="text-white font-bold text-lg mb-2">Leszcz</h4>
          <div className="flex gap-2">
            <div className="bg-black/30 px-3 py-1.5 rounded-xl flex items-center gap-1.5 border border-white/5">
              <Ruler size={14} className="text-blue-400" />
              <span className="text-xs text-slate-200">300 cm</span>
            </div>
            <div className="bg-black/30 px-3 py-1.5 rounded-xl flex items-center gap-1.5 border border-white/5">
              <Weight size={14} className="text-blue-400" />
              <span className="text-xs text-slate-200">110.0 kg</span>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
};
