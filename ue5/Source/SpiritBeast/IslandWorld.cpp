#include "IslandMode.h"
#include "SpiritMesh.h"
#include "ProceduralMeshComponent.h"
#include "Components/InstancedStaticMeshComponent.h"
#include "Components/DirectionalLightComponent.h"
#include "Components/SkyLightComponent.h"
#include "Components/SkyAtmosphereComponent.h"
#include "Components/ExponentialHeightFogComponent.h"
#include "Engine/StaticMesh.h"
#include "Engine/World.h"
#include "GameFramework/Actor.h"
#include "Materials/MaterialInstanceDynamic.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"

namespace
{
template<class T> T* Mount(USceneComponent* Parent,FVector Offset=FVector::ZeroVector)
{
    auto* Component=NewObject<T>(Parent->GetOwner());
    Component->SetupAttachment(Parent);
    Component->SetRelativeLocation(Offset);
    Component->RegisterComponent();
    return Component;
}
UMaterialInstanceDynamic* Paint(UObject* Owner,uint32 RGB)
{
    UMaterialInterface* Base=LoadObject<UMaterialInterface>(nullptr,TEXT("/Engine/BasicShapes/BasicShapeMaterial.BasicShapeMaterial"));
    if (!Base) return nullptr;
    auto* Mat=UMaterialInstanceDynamic::Create(Base,Owner);
    Mat->SetVectorParameterValue(TEXT("Color"),FLinearColor::FromSRGBColor(FColor(RGB>>16,(RGB>>8)&255,RGB&255)));
    return Mat;
}

struct FModelBuilder
{
    USceneComponent* Parent;
    TArray<TObjectPtr<USceneComponent>>* Joints;
    UProceduralMeshComponent* Mesh=nullptr;
    TArray<FVector> Points,Normals;
    TArray<int32> Triangles;
    uint32 Tint=0;
    void Begin(unsigned Part,const float* P)
    {
        Mesh=Mount<UProceduralMeshComponent>(Parent,FVector(P[0],P[1],P[2]));
        Mesh->SetCollisionEnabled(ECollisionEnabled::NoCollision);
        if (Part && Joints) Joints->Add(Mesh);
    }
    void Section(unsigned Color,unsigned Count,unsigned Indices)
    {
        Tint=Color; Points.Reset(Count); Normals.Reset(Count); Triangles.Reset(Indices);
    }
    void Point(SpiritMesh::Vertex V) { Points.Emplace(V.X,V.Y,V.Z); Normals.Emplace(V.NX,V.NY,V.NZ); }
    void Index(unsigned I) { Triangles.Add(I); }
    void End(unsigned S)
    {
        Mesh->CreateMeshSection(S,Points,Triangles,Normals,TArray<FVector2D>(),TArray<FColor>(),TArray<FProcMeshTangent>(),false);
        Mesh->SetMaterial(S,Paint(Mesh,Tint));
    }
    FModelBuilder(USceneComponent* InParent,TArray<TObjectPtr<USceneComponent>>* InJoints):Parent(InParent),Joints(InJoints){}
};
bool Model(USceneComponent* Parent,const FString& Id,TArray<TObjectPtr<USceneComponent>>* Joints=nullptr)
{
    TArray<uint8> Bytes;
    FModelBuilder Builder(Parent,Joints);
    return FFileHelper::LoadFileToArray(Bytes,*(FPaths::ProjectContentDir()/TEXT("SpiritData")/(Id+TEXT(".sbm"))))
        && SpiritMesh::Reader(Bytes.GetData(),Bytes.Num()).Parse(Builder);
}
FVector WorldPoint(double X,double Z,double Height=0) { return FVector(-100*Z,100*X,Height); }
FVector Location(const TSharedPtr<FJsonObject>& Obj) { return WorldPoint(Obj->GetNumberField(TEXT("x")),Obj->GetNumberField(TEXT("z"))); }
FVector Endpoint(const TArray<TSharedPtr<FJsonValue>>& A) { return WorldPoint(A[0]->AsNumber(),A[1]->AsNumber()); }
}

void AIslandWalker::BuildWorld()
{
    AActor* Land=GetWorld()->SpawnActor<AActor>();
    auto* Root=NewObject<USceneComponent>(Land);
    Land->SetRootComponent(Root);
    Root->RegisterComponent();
    auto* Sun=Mount<UDirectionalLightComponent>(Root);
    Sun->SetWorldRotation(FRotator(-43,-32,0));
    Sun->SetIntensity(4.f);
    Sun->SetAtmosphereSunLight(true);
    Mount<USkyAtmosphereComponent>(Root);
    auto* Sky=Mount<USkyLightComponent>(Root);
    Sky->SetIntensity(1.25f);
    Sky->RecaptureSky();
    Mount<UExponentialHeightFogComponent>(Root,FVector(0,0,-500))->SetFogDensity(.012f);

    // 相同形状、材质和碰撞规则共用一组实例。地形以厘米构造。
    TMap<FString,UInstancedStaticMeshComponent*> Batches;
    auto Place=[&](const FString& Shape,int32 Tint,FVector P,FVector Size,bool Solid=false,FRotator Rotation=FRotator::ZeroRotator)
    {
        const FString Key=Shape+FString::FromInt(Tint)+(Solid?TEXT("S"):TEXT("N"));
        auto*& Batch=Batches.FindOrAdd(Key);
        if (!Batch)
        {
            Batch=Mount<UInstancedStaticMeshComponent>(Root);
            Batch->SetStaticMesh(LoadObject<UStaticMesh>(nullptr,*(TEXT("/Engine/BasicShapes/")+Shape+TEXT(".")+Shape)));
            Batch->SetMaterial(0,Paint(Batch,Tint));
            Batch->SetCollisionProfileName(Solid?FName(TEXT("BlockAll")):FName(TEXT("NoCollision")));
            Batch->SetCanEverAffectNavigation(false);
        }
        Batch->AddInstance(FTransform(Rotation,P,Size/100.0));
    };
    const auto WorldData=Chapter->GetObjectField(TEXT("world"));
    FRandomStream Random(7324);
    for (const auto& Item:WorldData->GetArrayField(TEXT("islands")))
    {
        const auto Obj=Item->AsObject();
        const FVector Center=Location(Obj);
        const double Radius=Obj->GetNumberField(TEXT("r"))*100;
        for (int32 K=0;K<4;++K)
        {
            const double D=Radius*(2-.31*K);
            Place(TEXT("Cylinder"),Obj->GetIntegerField(K?TEXT("cliffColor"):TEXT("topColor")),
                  Center-FVector(0,0,200+400*K),FVector(D,D,400),K==0);
        }
        for (int32 I=0;I<95;++I)
        {
            const float Angle=Random.FRand()*2*PI;
            const FVector P=Center+FVector(FMath::Cos(Angle),FMath::Sin(Angle),0)*Radius*Random.FRandRange(.65f,.95f);
            const double H=Random.FRandRange(270,620);
            Place(TEXT("Cylinder"),0x865536,P+FVector(0,0,H*.24),FVector(43,43,H*.48));
            Place(TEXT("Sphere"),I%2?0x449773:0x70b96b,P+FVector(0,0,H*.68),FVector(H*.58,H*.56,H*.82));
        }
    }
    for (const auto& Item:WorldData->GetArrayField(TEXT("spans")))
    {
        const auto Obj=Item->AsObject();
        const FVector A=Endpoint(Obj->GetArrayField(TEXT("a"))), B=Endpoint(Obj->GetArrayField(TEXT("b")));
        const double Width=Obj->GetNumberField(TEXT("half"))*200;
        const auto Rot=(B-A).Rotation();
        Place(TEXT("Cube"),0x8d5639,(A+B)*.5-FVector(0,0,24),FVector((B-A).Size()+80,Width,48),true,Rot);
        const int32 Count=FMath::CeilToInt((B-A).Size()/50.);
        for (int32 I=0;I<=Count;++I)
            Place(TEXT("Cube"),Obj->GetIntegerField(I%2?TEXT("deckA"):TEXT("deckB")),FMath::Lerp(A,B,double(I)/Count),FVector(47,Width+15,5),false,Rot);
    }
    const auto AltarPos=Location(Chapter->GetObjectField(TEXT("landmarks"))->GetObjectField(TEXT("altar")));
    const auto GatePos=Location(Chapter->GetArrayField(TEXT("trials"))[0]->AsObject());
    Targets={AltarPos,GatePos};
    for (const auto& P:Targets)
    {
        Place(TEXT("Cylinder"),0xefe3b9,P,FVector(550,550,16));
        Place(TEXT("Cylinder"),0x7ab6a6,P+FVector(0,0,9),FVector(475,475,7));
    }
    for (int32 I=0;I<3;I++)
        Place(TEXT("Cylinder"),0xffd582,AltarPos+FVector(30,(I-1)*132,47),FVector(102,102,84));
    for (int32 I=0;I<25;++I)
    {
        const double T=I*PI/24;
        Place(TEXT("Sphere"),I%3?0x587fc2:0xffca65,GatePos+FVector(0,220*FMath::Cos(T),220*FMath::Sin(T)+15),FVector(42));
    }
    auto* Owl=Mount<USceneComponent>(Root,Location(Chapter->GetObjectField(TEXT("npcs"))->GetObjectField(TEXT("owl"))));
    Owl->SetRelativeRotation(FRotator(0,145,0));
    Marker=Mount<UStaticMeshComponent>(Root);
    auto* Beacon=CastChecked<UStaticMeshComponent>(Marker.Get());
    Beacon->SetStaticMesh(LoadObject<UStaticMesh>(nullptr,TEXT("/Engine/BasicShapes/Cube.Cube")));
    Beacon->SetMaterial(0,Paint(Beacon,0xffbe3f));
    Beacon->SetCollisionEnabled(ECollisionEnabled::NoCollision);
    Beacon->SetRelativeScale3D(FVector(.52));
    Pet=Mount<USceneComponent>(Root);
    Pet->SetRelativeScale3D(FVector(.72));
    Pet->SetWorldLocation(StartPoint+FVector(-100,80,40));
    bReady=Model(Figure,TEXT("hero_fox"),&Limbs) && Model(Pet,TEXT("pet_firefly")) && Model(Owl,TEXT("npc_owl"));
}
