import React from 'react';
import { Image, ChevronRight } from 'lucide-react';

export const SpotGallery = () => {
  const images = [
    "https://images.unsplash.com/photo-1632770464847-fc39677ef05b?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxsYWtlJTIwc2NlbmVyeSUyMHBvbGFuZHxlbnwxfHx8fDE3Njc0Nzg3MDJ8MA&ixlib=rb-4.1.0&q=80&w=1080&utm_source=figma&utm_medium=referral",
    "https://images.unsplash.com/photo-1607378515197-062e5aadb8cf?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxsYWtlJTIwc3Vuc2V0JTIwZmlzaGluZ3xlbnwxfHx8fDE3Njc0Nzg3MTd8MA&ixlib=rb-4.1.0&q=80&w=1080&utm_source=figma&utm_medium=referral",
    "https://images.unsplash.com/photo-1569466950474-f25a948c4fcf?crop=entropy&cs=tinysrgb&fit=max&fm=jpg&ixid=M3w3Nzg4Nzd8MHwxfHNlYXJjaHwxfHxuYXR1cmUlMjBsYWtlJTIwd2F0ZXJ8ZW58MXx8fHwxNzY3NDc4NzIxfDA&ixlib=rb-4.1.0&q=80&w=1080&utm_source=figma&utm_medium=referral"
  ];

  return (
    <div className="mx-2 mt-4 mb-8 p-5 rounded-[2.5rem] bg-[#1a1f26] border border-white/5 shadow-2xl relative overflow-hidden font-sans">
       <div className="flex items-center justify-between mb-6">
            <h3 className="text-white font-bold text-lg flex items-center gap-2">
                <div className="p-1.5 rounded-lg bg-indigo-500/10 border border-indigo-500/20">
                    <Image size={16} className="text-indigo-400" />
                </div>
                Zdjęcia z miejscówki
            </h3>
            <button className="text-slate-500 text-[10px] font-bold uppercase tracking-wider flex items-center gap-1 hover:text-white transition-colors">
              Galeria <ChevronRight size={12} />
            </button>
       </div>

      <div className="grid grid-cols-2 gap-3">
        {images.map((src, index) => (
          <div key={index} className={`rounded-2xl overflow-hidden relative group aspect-square border border-white/5 ${index === 0 ? 'col-span-2 aspect-video' : ''}`}>
            <img 
              src={src}
              alt={`Spot photo ${index + 1}`}
              className="w-full h-full object-cover transition-transform duration-700 group-hover:scale-110"
            />
            <div className="absolute inset-0 bg-gradient-to-t from-black/60 via-transparent to-transparent opacity-60 group-hover:opacity-40 transition-opacity" />
            
            {/* Optional caption or user info on hover could go here */}
          </div>
        ))}
      </div>
    </div>
  );
};
