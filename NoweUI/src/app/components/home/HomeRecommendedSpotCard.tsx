import React from 'react';
import { MapPin, Star, Navigation } from 'lucide-react';
import { ImageWithFallback } from '../figma/ImageWithFallback';

interface RecommendedSpotProps {
  name: string;
  distance: string;
  rating: number;
  image: string;
}

export const HomeRecommendedSpotCard = ({ name, distance, rating, image }: RecommendedSpotProps) => {
  return (
    <div className="min-w-[200px] w-[200px] bg-[#1F2B48] rounded-[1.5rem] p-3 shadow-lg border border-white/5 relative overflow-hidden group active:scale-95 transition-transform">
        
        {/* Image */}
        <div className="h-28 rounded-[1rem] overflow-hidden relative mb-3">
             <ImageWithFallback 
                src={image} 
                alt={name} 
                className="w-full h-full object-cover group-hover:scale-110 transition-transform duration-500"
             />
             <div className="absolute top-2 right-2 bg-black/40 backdrop-blur-md px-2 py-1 rounded-lg flex items-center gap-1">
                 <Star size={10} className="text-yellow-400 fill-yellow-400" />
                 <span className="text-[10px] font-bold text-white">{rating}</span>
             </div>
        </div>

        {/* Info */}
        <div className="px-1">
            <h4 className="text-white font-bold text-sm truncate mb-1">{name}</h4>
            
            <div className="flex items-center justify-between">
                <div className="flex items-center gap-1 text-blue-200/80">
                    <MapPin size={12} />
                    <span className="text-[10px] font-medium">{distance}</span>
                </div>
                
                <button className="w-7 h-7 rounded-full bg-[#426BC2] flex items-center justify-center text-white shadow-lg hover:bg-[#5B8DEF] transition-colors">
                    <Navigation size={12} />
                </button>
            </div>
        </div>
    </div>
  );
};
