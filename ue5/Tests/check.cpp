#include "IslandRules.h"
#include "SpiritMesh.h"
#include <cassert>
#include <fstream>
#include <iostream>
#include <vector>
#include <algorithm>
#include <string>
using namespace IslandRules;
struct Audit
{
    unsigned Parts=0,Triangles=0;
    float ZMin=10000,ZMax=-10000;
    void Begin(unsigned Id,const float*) { assert(Id==Parts++); }
    void Section(unsigned RGB,unsigned N,unsigned M) { assert(RGB<=0xffffff && N>=3); Triangles+=M/3; }
    void Point(SpiritMesh::Vertex V) {
        ZMin=std::min(V.Z,ZMin); ZMax=std::max(V.Z,ZMax);
        assert(std::abs(V.X)<500 && std::abs(V.Y)<500 && std::abs(V.Z)<500);
    }
    void Index(unsigned) {}
    void End(unsigned) {}
};
int main(int argc,char** argv)
{
    assert(argc==10);
    for(int i=1;i<argc;++i)
    {
        std::ifstream file(argv[i],std::ios::binary);
        std::vector<unsigned char> bytes(std::istreambuf_iterator<char>(file),{});
        Audit mesh,partial;
        assert(SpiritMesh::Reader(bytes.data(),bytes.size()).Parse(mesh));
        assert(!SpiritMesh::Reader(bytes.data(),bytes.size()-1).Parse(partial));
        assert(mesh.Parts==(std::string(argv[i]).find("hero_")!=std::string::npos?5u:1u));
        assert(mesh.ZMax-mesh.ZMin>30);
        std::cout<<argv[i]<<" parts="<<mesh.Parts<<" triangles="<<mesh.Triangles<<" Z="<<mesh.ZMin<<".."<<mesh.ZMax<<"\n";
    }
    Altar altar;
    assert(altar.Place(1,2)==Result::Miss && altar.Filled==0);
    assert(altar.Place(2,2)==Result::Match && altar.Place(0,0)==Result::Match);
    assert(altar.Place(3,3)==Result::Complete && altar.Place(3,3)==Result::Ignore);
    Progress p;
    assert(!p.Award(1,18,26,1) && p.Award(0,25,35,0) && !p.Award(0,25,35,0));
    assert(p.Award(1,18,26,1) && !p.Award(1,18,26,1));
    assert(p.Stage==2 && p.Acorns==43 && p.XP==61 && p.Dust==1);
    Memory m;
    for(int i=0;i<3;++i) {
        assert(m.Flip(0)==Result::Reveal && m.Flip(0)==Result::Ignore);
        assert(m.Flip(2)==(i==2?Result::Retry:Result::Miss));
        assert(m.Flip(1)==Result::Ignore && m.Hearts==2-i);
        m.HideMismatch();
    }
    assert(m.Flip(1)==Result::Ignore);
    std::array<int,6> order{0,1,2,3,4,5};
    int tested=0;
    do {
        Memory board;
        board.Order=order;
        for(int j=0;j<6;++j) {
            int index=static_cast<int>(std::find(order.begin(),order.end(),j)-order.begin());
            assert(board.Flip(index)==(j==5?Result::Complete:j%2?Result::Match:Result::Reveal));
            assert(board.Flip(index)==Result::Ignore);
        }
        assert(board.Pairs==3 && board.Hearts==3);
        ++tested;
    } while (std::next_permutation(order.begin(),order.end()));
    assert(tested==720);
    std::cout<<"通过：9 个网格与截断检查、石坛、失败重试、720 种翻牌排列、奖励幂等\n";
}
