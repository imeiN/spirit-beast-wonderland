#pragma once
#include <cstdint>
#include <cstring>
#include <cmath>
namespace SpiritMesh
{
struct Vertex { float X,Y,Z,NX,NY,NZ; };
static_assert(sizeof(Vertex)==24);
class Reader
{
    const unsigned char* Data;
    int Left;
    bool Read(void* Out,int Bytes)
    {
        if (Bytes<0 || Bytes>Left) return false;
        std::memcpy(Out,Data,Bytes);
        Data+=Bytes; Left-=Bytes;
        return true;
    }
public:
    Reader(const unsigned char* Input,int Size): Data(Input), Left(Size) {}
    template<class Visitor>
    bool Parse(Visitor& Sink)
    {
        std::uint32_t Magic=0,Parts=0;
        if (!Read(&Magic,4) || Magic!=0x314d4253 || !Read(&Parts,4) || (Parts!=1 && Parts!=5)) return false;
        for (unsigned Part=0;Part<Parts;++Part)
        {
            float Pivot[3];
            unsigned Sections=0;
            if (!Read(Pivot,12) || !Read(&Sections,4) || Sections==0 || Sections>128) return false;
            for (float V:Pivot) if (!std::isfinite(V)) return false;
            Sink.Begin(Part,Pivot);
            for (unsigned S=0;S<Sections;++S)
            {
                unsigned Color=0,N=0,M=0;
                if (!Read(&Color,4) || !Read(&N,4) || !Read(&M,4) || !N || N>250000 || !M || M%3 || M>1500000) return false;
                if (N*24+M*4>static_cast<unsigned>(Left)) return false;
                Sink.Section(Color,N,M);
                for (unsigned I=0;I<N;I++)
                {
                    Vertex V;
                    if (!Read(&V,24) || !std::isfinite(V.X+V.Y+V.Z+V.NX+V.NY+V.NZ)) return false;
                    Sink.Point(V);
                }
                for (unsigned I=0;I<M;I++)
                {
                    unsigned Index=0;
                    if (!Read(&Index,4) || Index>=N) return false;
                    Sink.Index(Index);
                }
                Sink.End(S);
            }
        }
        return Left==0;
    }
};
}
