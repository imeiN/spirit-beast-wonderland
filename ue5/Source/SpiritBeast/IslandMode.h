#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/Character.h"
#include "GameFramework/HUD.h"
#include "GameFramework/SaveGame.h"
#include "Dom/JsonObject.h"
#include "IslandRules.h"
#include "IslandMode.generated.h"

UCLASS()
class AIslandMode : public AGameModeBase
{
    GENERATED_BODY()
public:
    AIslandMode();
};

UCLASS()
class UIslandSave : public USaveGame
{
    GENERATED_BODY()
public:
    UPROPERTY(SaveGame) int32 Stage=0;
    UPROPERTY(SaveGame) int32 Acorns=0;
    UPROPERTY(SaveGame) int32 XP=0;
    UPROPERTY(SaveGame) int32 Dust=0;
};

UCLASS()
class AIslandWalker : public ACharacter
{
    GENERATED_BODY()
public:
    AIslandWalker();
    virtual void BeginPlay() override;
    virtual void Tick(float DeltaSeconds) override;
    void Choose(int32 Index);
    void Interact();
    FVector Goal() const;
    bool Near() const;

    IslandRules::Progress Progress;
    IslandRules::Altar Altar;
    IslandRules::Memory Memory;
    TArray<FString> Faces, Stones, Bowls;
    FString Message, Quest;
    bool bPlaying=false, bReady=false, bSaveError=false;
private:
    TSharedPtr<FJsonObject> Chapter;
    TArray<FVector> Targets;
    UPROPERTY() TObjectPtr<USceneComponent> Figure;
    UPROPERTY() TObjectPtr<USceneComponent> Pet;
    UPROPERTY() TArray<TObjectPtr<USceneComponent>> Limbs;
    UPROPERTY() TObjectPtr<USceneComponent> Marker;
    float Phase=0, RevealTime=0;
    FVector StartPoint;
    void BuildWorld();
    void BeginMemory();
    void Finish();
    void RefreshGoal();
    void SaveProgress();
};

UCLASS()
class AIslandHUD : public AHUD
{
    GENERATED_BODY()
public:
    virtual void DrawHUD() override;
    virtual void NotifyHitBoxClick(FName BoxName) override;
};
