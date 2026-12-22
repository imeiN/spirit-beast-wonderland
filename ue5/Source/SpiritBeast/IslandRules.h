#pragma once
#include <array>

// 纯逻辑，UE 与独立 C++ 测试共用。牌面顺序由调用方洗牌。
namespace IslandRules
{
enum class Result { Ignore, Miss, Reveal, Match, Complete, Retry };
struct Altar
{
    int Filled = 0;
    Result Place(int Stone, int Expected)
    {
        if (Filled == 3 || Stone < 0 || Stone >= 4) return Result::Ignore;
        if (Stone != Expected) return Result::Miss;
        return ++Filled == 3 ? Result::Complete : Result::Match;
    }
};

struct Memory
{
    std::array<int,6> Order{0,1,2,3,4,5};
    std::array<bool,6> Matched{};
    int First = -1, Second = -1, Hearts = 3, Pairs = 0;
    bool Visible(int I) const { return Matched[I] || I == First || I == Second; }
    Result Flip(int I)
    {
        if (I<0 || I>=6 || Hearts<=0 || Second>=0 || Visible(I)) return Result::Ignore;
        if (First<0) { First=I; return Result::Reveal; }
        if (Order[I]/2 != Order[First]/2)
        {
            Second=I;
            return --Hearts == 0 ? Result::Retry : Result::Miss;
        }
        Matched[I]=Matched[First]=true;
        First=-1;
        return ++Pairs == 3 ? Result::Complete : Result::Match;
    }
    void HideMismatch() { if (Second>=0) First=Second=-1; }
};
struct Progress
{
    int Stage=0, Acorns=0, XP=0, Dust=0;
    bool Award(int ExpectedStage,int Nuts,int Experience,int Stars)
    {
        if (Stage!=ExpectedStage || Stage>=2) return false;
        ++Stage;
        Acorns+=Nuts; XP+=Experience; Dust+=Stars;
        return true;
    }
};
}
