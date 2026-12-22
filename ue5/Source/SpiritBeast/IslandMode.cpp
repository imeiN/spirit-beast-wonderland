#include "IslandMode.h"
#include "Camera/CameraComponent.h"
#include "Components/CapsuleComponent.h"
#include "GameFramework/PlayerController.h"
#include "GameFramework/CharacterMovementComponent.h"
#include "GameFramework/SpringArmComponent.h"
#include "InputCoreTypes.h"
#include "Kismet/GameplayStatics.h"
#include "Misc/FileHelper.h"
#include "Misc/Paths.h"
#include "Serialization/JsonReader.h"
#include "Serialization/JsonSerializer.h"

namespace
{
const FString Slot(TEXT("SpiritBeast_Dawn_1"));
void Cursor(APlayerController* PC, bool Show)
{
    if (!PC) return;
    PC->bShowMouseCursor=Show;
    if (Show) PC->SetInputMode(FInputModeGameAndUI().SetHideCursorDuringCapture(false));
    else PC->SetInputMode(FInputModeGameOnly());
}
}
AIslandMode::AIslandMode()
{
    DefaultPawnClass=AIslandWalker::StaticClass();
    HUDClass=AIslandHUD::StaticClass();
}

AIslandWalker::AIslandWalker()
{
    PrimaryActorTick.bCanEverTick=true;
    GetCapsuleComponent()->InitCapsuleSize(38,96);
    bUseControllerRotationYaw=false;
    GetCharacterMovement()->bOrientRotationToMovement=true;
    GetCharacterMovement()->RotationRate=FRotator(0,600,0);
    GetCharacterMovement()->MaxWalkSpeed=650;
    GetCharacterMovement()->JumpZVelocity=510;
    Figure=CreateDefaultSubobject<USceneComponent>(TEXT("Explorer"));
    Figure->SetupAttachment(RootComponent);
    Figure->SetRelativeLocation(FVector(0,0,-96));
    Figure->SetRelativeScale3D(FVector(.63));
    auto* Boom=CreateDefaultSubobject<USpringArmComponent>(TEXT("CameraArm"));
    Boom->SetupAttachment(RootComponent);
    Boom->TargetArmLength=540;
    Boom->TargetOffset=FVector(0,0,62);
    Boom->bUsePawnControlRotation=true;
    Boom->bEnableCameraLag=true;
    auto* Camera=CreateDefaultSubobject<UCameraComponent>(TEXT("View"));
    Camera->SetupAttachment(Boom,USpringArmComponent::SocketName);
    Camera->FieldOfView=76;
}

void AIslandWalker::BeginPlay()
{
    Super::BeginPlay();
    FString Json;
    TSharedPtr<FJsonObject> Pack;
    Message=TEXT("内容加载失败，请检查 SpiritData 和日志");
    if (!FFileHelper::LoadFileToString(Json,*(FPaths::ProjectContentDir()/TEXT("SpiritData/World.json")))
        || !FJsonSerializer::Deserialize(TJsonReaderFactory<>::Create(Json),Pack)
        || !Pack.IsValid() || Pack->GetIntegerField(TEXT("version"))!=1) return;
    Chapter=Pack->GetArrayField(TEXT("chapters"))[0]->AsObject();
    const auto Puzzle=Chapter->GetObjectField(TEXT("puzzles"))->GetObjectField(TEXT("altar_oracle"));
    for (const auto& V:Puzzle->GetArrayField(TEXT("stones"))) Stones.Add(V->AsString());
    for (const auto& V:Puzzle->GetArrayField(TEXT("bowls"))) Bowls.Add(V->AsObject()->GetStringField(TEXT("char")));
    StartPoint=FVector(-340,-200,125);
    BuildWorld();
    if (!bReady || Stones.Num()!=4 || Bowls.Num()!=3) { bReady=false; return; }
    if (UGameplayStatics::DoesSaveGameExist(Slot,0))
    {
        auto* Data=Cast<UIslandSave>(UGameplayStatics::LoadGameFromSlot(Slot,0));
        if (!Data || Data->Stage<0 || Data->Stage>2)
        {
            bReady=false; Message=TEXT("晨曦存档无法读取，已停止写入"); return;
        }
        Progress={Data->Stage,Data->Acorns,Data->XP,Data->Dust};
    }
    SetActorLocation(StartPoint,false,nullptr,ETeleportType::TeleportPhysics);
    Message.Empty();
    RefreshGoal();
}
FVector AIslandWalker::Goal() const { return Targets[FMath::Min(Progress.Stage,1)]; }
bool AIslandWalker::Near() const { return bReady && Progress.Stage<2 && FVector::Dist2D(GetActorLocation(),Goal())<520; }

void AIslandWalker::RefreshGoal()
{
    Marker->SetVisibility(Progress.Stage<2);
    Quest=Progress.Stage<2 ? Chapter->GetArrayField(TEXT("mainline"))[Progress.Stage]->AsObject()->GetStringField(TEXT("hint"))
                           : TEXT("晨曦群岛 · 两项试炼已完成，自由探索");
}

void AIslandWalker::Tick(float Dt)
{
    Super::Tick(Dt);
    auto* PC=Cast<APlayerController>(GetController());
    if (!PC || !bReady) return;
    Phase+=Dt;
    if (Phase==Dt) PC->SetControlRotation(FRotator(-18,-23,0));
    if (GetActorLocation().Z < -650)
    {
        GetCharacterMovement()->StopMovementImmediately();
        SetActorLocation(StartPoint,false,nullptr,ETeleportType::TeleportPhysics);
    }
    const auto Yaw=FRotator(0,PC->GetControlRotation().Yaw,0);
    const FVector Side=FRotationMatrix(Yaw).GetUnitAxis(EAxis::Y);
    const auto Down=[PC](const FKey& K){return PC->IsInputKeyDown(K)?1.f:0.f;};
    const auto Press=[PC](const FKey& K){return PC->WasInputKeyJustPressed(K);};
    if (!bPlaying)
    {
        float DX=0,DY=0;
        PC->GetInputMouseDelta(DX,DY);
        const float Pitch=FRotator::NormalizeAxis(PC->GetControlRotation().Pitch);
        PC->SetControlRotation(FRotator(FMath::Clamp(Pitch+DY*.15f,-65.f,10.f),
            Yaw.Yaw+DX*.15f+(Down(EKeys::Right)-Down(EKeys::Left))*110*Dt,0));
        AddMovementInput(Yaw.Vector(),Down(EKeys::W)-Down(EKeys::S));
        AddMovementInput(Side,Down(EKeys::D)-Down(EKeys::A));
        if (Press(EKeys::SpaceBar)) Jump();
        if (!Down(EKeys::SpaceBar)) StopJumping();
        if (Press(EKeys::E)) Interact();
    }
    else
    {
        if (RevealTime>0)
        {
            RevealTime-=Dt;
            if (RevealTime<=0)
            {
                if (!Memory.Hearts) BeginMemory();
                else Memory.HideMismatch();
            }
        }
        if (Press(EKeys::BackSpace)) { bPlaying=false; Message.Empty(); Cursor(PC,false); }
        else
        {
            const FKey Keys[]={EKeys::One,EKeys::Two,EKeys::Three,EKeys::Four,EKeys::Five,EKeys::Six};
            for (int32 I=0;I<6;++I) if (Press(Keys[I])) { Choose(I); break; }
        }
    }
    const float Speed=FMath::Min(1.f,float(GetVelocity().Size2D()/500));
    const float Swing=FMath::Sin(Phase*12)*Speed;
    for (int32 I=0;I<Limbs.Num();++I)
        Limbs[I]->SetRelativeRotation(FRotator((I==0||I==3?1:-1)*Swing*30,0,0));
    Figure->SetRelativeLocation(FVector(0,0,-96+FMath::Abs(Swing)*5));
    const auto Follow=GetActorLocation()-Yaw.Vector()*85+Side*116+FVector(0,0,38+16*FMath::Sin(Phase*3));
    Pet->SetWorldLocation(FMath::VInterpTo(Pet->GetComponentLocation(),Follow,Dt,5));
    Pet->SetWorldRotation(Yaw);
    Marker->SetWorldLocationAndRotation(Goal()+FVector(0,0,350+22*FMath::Sin(Phase*3)),FRotator(45,Phase*75,35));
}

void AIslandWalker::Interact()
{
    if (bPlaying || !Near()) return;
    bPlaying=true;
    Cursor(Cast<APlayerController>(GetController()),true);
    GetCharacterMovement()->StopMovementImmediately();
    if (Progress.Stage==0)
    {
        Altar={};
        Message=Chapter->GetObjectField(TEXT("dialogs"))->GetObjectField(TEXT("owl_altar"))
            ->GetObjectField(TEXT("initial"))->GetArrayField(TEXT("lines"))[1]->AsString();
    }
    else BeginMemory();
}
void AIslandWalker::BeginMemory()
{
    Memory={}; RevealTime=0; Faces.Reset();
    TArray<TSharedPtr<FJsonObject>> Pool;
    for (const auto& Q:Chapter->GetArrayField(TEXT("questions")))
        if (Q->AsObject()->GetStringField(TEXT("subject"))==TEXT("chinese")) Pool.Add(Q->AsObject());
    while (Faces.Num()<6 && !Pool.IsEmpty())
    {
        const int32 I=FMath::RandRange(0,Pool.Num()-1);
        const auto Quiz=Pool[I]->GetObjectField(TEXT("quiz"));
        const auto Answer=Quiz->GetArrayField(TEXT("opts"))[Quiz->GetIntegerField(TEXT("a"))]->AsString();
        const auto Prompt=Quiz->GetStringField(TEXT("q"));
        if (!Faces.Contains(Answer) && !Faces.Contains(Prompt)) { Faces.Add(Prompt); Faces.Add(Answer); }
        Pool.RemoveAtSwap(I);
    }
    if (Faces.Num()!=6) { bReady=false; Message=TEXT("配对题目不足"); return; }
    for (int32 I=5;I>0;--I) Swap(Memory.Order[I],Memory.Order[FMath::RandRange(0,I)]);
    Message=TEXT("翻开两张牌，把问题和答案配成一对");
}

void AIslandWalker::Choose(int32 Index)
{
    if (!bReady || !bPlaying || RevealTime>0) return;
    using IslandRules::Result;
    if (Progress.Stage==0)
    {
        const auto Answer=Altar.Place(Index,Stones.IndexOfByKey(Bowls[Altar.Filled]));
        if (Answer==Result::Complete) Finish();
        else if (Answer==Result::Miss) Message=TEXT("再看看图案，找一找对应的古画石");
        else if (Answer==Result::Match) Message=TEXT("石碗亮起来了，继续吧！");
        return;
    }
    switch (Memory.Flip(Index))
    {
    case Result::Miss: Message=TEXT("记住这两张牌的位置，再试试"); RevealTime=1; break;
    case Result::Retry: Message=TEXT("爱心用完了，重新洗牌"); RevealTime=1.6f; break;
    case Result::Reveal: Message=TEXT("翻开另一张牌"); break;
    case Result::Match: Message=TEXT("配对成功！"); break;
    case Result::Complete: Finish(); break;
    default: break;
    }
}

void AIslandWalker::Finish()
{
    const int32 Step=Progress.Stage;
    const auto Task=Step==0 ? Chapter->GetObjectField(TEXT("puzzles"))->GetObjectField(TEXT("altar_oracle"))
                            : Chapter->GetArrayField(TEXT("trials"))[0]->AsObject();
    const auto Reward=Task->GetObjectField(TEXT("reward"));
    const int32 Nuts=Reward->GetIntegerField(TEXT("acorns")), Experience=Reward->GetIntegerField(TEXT("xp"));
    if (!Progress.Award(Step,Nuts,Experience,Step==1?Reward->GetIntegerField(TEXT("stardust")):0)) return;
    bPlaying=false;
    Cursor(Cast<APlayerController>(GetController()),false);
    SaveProgress();
    RefreshGoal();
    Message=FString::Printf(TEXT("完成 · 橡果 +%d   经验 +%d"),Nuts,Experience);
}
void AIslandWalker::SaveProgress()
{
    auto* Data=CastChecked<UIslandSave>(UGameplayStatics::CreateSaveGameObject(UIslandSave::StaticClass()));
    Data->Stage=Progress.Stage; Data->Acorns=Progress.Acorns; Data->XP=Progress.XP; Data->Dust=Progress.Dust;
    bSaveError=!UGameplayStatics::SaveGameToSlot(Data,Slot,0);
}
