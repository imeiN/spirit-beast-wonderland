#include "IslandMode.h"
#include "Engine/Canvas.h"
#include "Engine/Engine.h"
#include "GameFramework/PlayerController.h"

void AIslandHUD::NotifyHitBoxClick(FName BoxName)
{
    if (auto* Player=Cast<AIslandWalker>(GetOwningPawn()))
    {
        if (BoxName==TEXT("Open")) Player->Interact();
        else Player->Choose(FCString::Atoi(*BoxName.ToString())-1);
    }
}
void AIslandHUD::DrawHUD()
{
    Super::DrawHUD();
    auto* Player=Cast<AIslandWalker>(GetOwningPawn());
    if (!Canvas || !Player) return;
    const float S=FMath::Min(Canvas->SizeX/1280.f,Canvas->SizeY/720.f);
    const float X0=(Canvas->SizeX-1280*S)*.5f,Y0=(Canvas->SizeY-720*S)*.5f;
    const FLinearColor Ink(.018f,.055f,.088f,.95f), Gold(1,.72f,.25f), Mint(.46f,.94f,.76f), Paper(1,.97f,.86f);
    auto Box=[&](float X,float Y,float W,float H,FLinearColor C)
    {
        DrawRect(C,X0+X*S,Y0+Y*S,W*S,H*S);
    };
    auto Label=[&](const FString& Text,float X,float Y,float W,float Scale,FLinearColor C)
    {
        auto* Font=GEngine->GetMediumFont();
        float TW=0,TH=0;
        GetTextSize(Text,TW,TH,Font,1);
        const float Size=S*FMath::Min(Scale,W/FMath::Max(TW,1.f));
        DrawText(Text,C,X0+X*S-TW*Size*.5f,Y0+Y*S-TH*Size*.5f,Font,Size);
    };
    Box(32,25,780,65,Ink);
    Label(Player->Quest,422,57,735,1.6f,Paper);
    const auto& P=Player->Progress;
    Box(850,25,398,65,Ink);
    Label(FString::Printf(TEXT("橡果 %d     经验 %d     星尘 %d"),P.Acorns,P.XP,P.Dust),1049,57,362,1.5f,Gold);
    if (!Player->bReady)
    {
        Label(Player->Message,640,360,1140,2,Gold);
        return;
    }
    if (!Player->bPlaying)
    {
        if (P.Stage<2)
        {
            const FVector Offset=Player->Goal()-Player->GetActorLocation();
            const float Angle=FRotator::NormalizeAxis(Offset.Rotation().Yaw-PlayerOwner->GetControlRotation().Yaw);
            const auto Dir=FMath::Abs(Angle)<12 ? TEXT("正前方") : (Angle>0 ? TEXT("向右转") : TEXT("向左转"));
            Box(490,108,300,50,Ink);
            Label(Player->Near()?FString(TEXT("E   开始挑战")):FString::Printf(TEXT("%s   %.0f 米"),Dir,Offset.Size2D()/100),640,133,280,1.5f,Gold);
            if (Player->Near()) AddHitBox({X0+490*S,Y0+108*S},{300*S,50*S},TEXT("Open"),true);
        }
        Box(275,610,730,82,Ink);
        Label(Player->bSaveError?TEXT("写档失败，请检查存储空间"):Player->Message,640,630,690,1.4f,Gold);
        Label(TEXT("WASD 移动    鼠标或左右键转向    空格跳跃    E 互动"),640,667,690,1.3f,Paper);
        return;
    }
    const bool IsAltar=P.Stage==0;
    const auto& Game=Player->Memory;
    Box(115,114,1050,517,Ink);
    Box(115,114,1050,4,Gold);
    const FString Title=IsAltar?FString::Printf(TEXT("日月山川石坛    找到「%s」    %d / 3"),*Player->Bowls[Player->Altar.Filled],Player->Altar.Filled)
        :FString::Printf(TEXT("记忆星阵    配对 %d / 3    爱心 %d"),Game.Pairs,Game.Hearts);
    Label(Title,640,164,900,2.1f,Gold);
    Label(Player->Message,640,218,955,1.35f,Paper);
    for (int32 I=0;I<(IsAltar?4:6);++I)
    {
        const float W=IsAltar?210:305,H=IsAltar?208:122;
        const float X=IsAltar?190+230*I:161+326*(I%3),Y=IsAltar?288:265+145*(I/3);
        const bool Open=IsAltar || Game.Visible(I);
        const auto Color=Open?(Game.Matched[I]?Mint:Paper):FLinearColor(.045f,.15f,.24f);
        Box(X,Y,W,H,Color);
        Box(X,Y+H-5,W,5,Open?Mint:Gold);
        Label(FString::FromInt(I+1),X+22,Y+20,30,1.2f,Open?Ink:Gold);
        AddHitBox({X0+X*S,Y0+Y*S},{W*S,H*S},FName(*FString::FromInt(I+1)),true);
        if (IsAltar)
        {
            const float CX=X+W*.5f,CY=Y+H*.5f;
            auto Stroke=[&](float A,float B,float C,float D)
            { DrawLine(X0+(CX+A)*S,Y0+(CY+B)*S,X0+(CX+C)*S,Y0+(CY+D)*S,Ink,5*S); };
            const FString& Symbol=Player->Stones[I];
            if (Symbol==TEXT("山"))
            {
                Stroke(-46,36,46,36); Stroke(0,-54,0,36);
                for (int K:{-46,46}) Stroke(K,-15,K,36);
            }
            else if (Symbol==TEXT("水"))
            {
                for (int K:{-34,0,34}) for (int J=-5;J<5;++J)
                    Stroke(K+8*FMath::Sin(J*.65f),J*10,K+8*FMath::Sin((J+1)*.65f),(J+1)*10);
            }
            else
            {
                const bool Sun=Symbol==TEXT("日");
                for (int J=0;J<48;++J)
                {
                    const float A=J*PI/24,B=(J+1)*PI/24;
                    auto Arc=[&](float T){return (Sun || T<PI?48.f:22.f)*FMath::Sin(T);};
                    Stroke(Arc(A),48*FMath::Cos(A),Arc(B),48*FMath::Cos(B));
                }
                if (Sun) Box(CX-6,CY-6,12,12,Ink);
            }
        }
        else if (Open)
        {
            const int Face=Game.Order[I];
            Label(Face%2?TEXT("答案"):TEXT("问题"),X+W/2,Y+24,W-50,1.1f,Ink);
            const auto& Text=Player->Faces[Face];
            if (Text.Len()<=12) Label(Text,X+W/2,Y+69,W-22,1.5f,Ink);
            else
            {
                const int32 Cut=(Text.Len()+1)/2;
                Label(Text.Left(Cut),X+W/2,Y+54,W-22,1.3f,Ink);
                Label(Text.Mid(Cut),X+W/2,Y+84,W-22,1.3f,Ink);
            }
        }
        else Label(TEXT("✦"),X+W/2,Y+H/2,W,2.8f,Gold);
    }
    Label(TEXT("点击卡片或按数字键选择      退格键返回"),640,588,860,1.3f,Mint);
}
