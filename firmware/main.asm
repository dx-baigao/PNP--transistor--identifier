$NOMOD51
$INCLUDE (8051.MCU)
VAL EQU 30H                 ; 30H~35H：六个候选各自的ADC值
MAIN: ACALL LCDINIT         ; 端口复位后全为FF；先初始化LCD
SCAN: ACALL MEAS            ; 测当前候选，结果存入VAL[R5]
 INC R5                     ; 下一个候选
 CJNE R5,#6,SCAN            ; 六个都测完？没完继续
 MOV 36H,#0                ; 最大值初值0
 MOV R1,#VAL                ; R1指向候选值数组
 MOV R2,#0                  ; R2＝数组下标0~5
MAX: MOV A,@R1              ; A＝VAL[i]
 CJNE A,36H,MAXNE          ; 与最大值比较并置进位
 SJMP NEXT                  ; 相等不更新
MAXNE: JC NEXT              ; C=1说明当前更小，不更新
 MOV 36H,A                 ; 当前更大：更新最大值
 MOV 37H,R2                 ; 37H＝最佳候选号
NEXT: INC R1                ; 指向下一个值
 INC R2                     ; 下标+1
 CJNE R2,#6,MAX             ; 六项都比较过？
 MOV A,36H                 ; 比较最大值与门限60
 CJNE A,#60,TH              ; 同时置进位
TH: JC $                    ; 最大值<60则原地停止（不显示假结果）
 MOV DPTR,#OKMSG            ; 通过：第一行显示识别成功
 ACALL PUTS
 MOV A,#0C0H                ; 写命令0C0H：光标定位到第二行
 ACALL CMD
 MOV DPTR,#ROLES            ; ROLES是按候选号排好的六条答案字符串
 MOV A,37H                  ; 取最佳候选号0~5
 MOV B,#12                  ; 每条字符串含结尾0共12字节
 MUL AB                     ; A=最佳候选号×12（作答案表内偏移）
 MOV R0,A                   ; R0＝字符偏移
RLOOP: MOV A,R0
 MOVC A,@A+DPTR             ; 取答案字符串的一个字符
 JZ $                    ; 遇0结束
 ACALL DAT                  ; 输出该字符到LCD
 INC R0                     ; 下一个字符
 SJMP RLOOP
MEAS: MOV DPTR,#TP2         ; 表TP2：每候选的P2输出码
 MOV A,R5
 MOVC A,@A+DPTR
 MOV P2,A                   ; 只让P2.e=0，导通对应Q2/Q3/Q4给T(e)供电
 MOV DPTR,#TP0              ; 表TP0：每候选的P0输出码
 MOV A,R5
 MOVC A,@A+DPTR
 MOV P0,A                   ; 对应基极下拉与集电极1kΩ负载置0，其余1断开
 MOV DPTR,#TMUX             ; 表TMUX：4051地址MA/MB的P3位
 MOV A,R5
 MOVC A,@A+DPTR
 ANL P3,#0CFH               ; 清P3.4/P3.5
 ORL P3,A                   ; 写MA/MB选Xc→SEN（T1/T2/T3之一）
 MOV A,#VAL                 ; R0指向VAL[R5]，后面直接用A存ADC值
 ADD A,R5
 MOV R0,A
 ACALL ADCRD                ; 读ADC0832 CH0：A=8位ADC值
 MOV @R0,A                  ; 保存ADC值
 MOV P0,#0FFH               ; 关低边
 MOV P2,#0FFH               ; 关高边供电
 RET
TP2:  DB 0FEH,0FEH,0FDH,0FDH,0FBH,0FBH ; 候选012,021,102,120,201,210的P2码
TP0:  DB 0DDH,0EBH,0DEH,0F3H,0EEH,0F5H ; P0：清基极位b和负载位3+c
TMUX: DB 20H,10H,20H,00H,10H,00H        ; c=0/1/2→MB MA=00/01/10
OKMSG: DB 'PNP IDENTIFIED',0
ROLES: DB '1=E 2=B 3=C',0,'1=E 2=C 3=B',0,'1=B 2=E 3=C',0,'1=C 2=E 3=B',0,'1=B 2=C 3=E',0,'1=C 2=B 3=E',0
LCDINIT: MOV R7,#40         ; LCD1602初始化(D4~7=P1.0~3,RS=P1.4,E=P1.5)：等20ms
 ACALL DLY
 MOV R5,#0                  ; RS=0：下面发命令半字节
 MOV A,#3                   ; 8位模式握手：连续3次送03H高半字节
 ACALL NIB
 ACALL NIB
 ACALL NIB
 MOV A,#2                   ; 送02H，切到4位数据模式
 ACALL NIB
 MOV A,#28H                 ; 4位接口、两行、5×8点阵
 ACALL CMD
 MOV A,#0CH                 ; 开显示、关光标
 ACALL CMD
 MOV A,#01H                 ; 清屏
 ACALL CMD
 MOV R7,#3                  ; 清屏需约1.6ms以上，延时等待
 ACALL DLY
 RET
CMD: MOV R5,#0              ; RS=0：送命令
 SJMP SEND
DAT: MOV R5,#10H            ; RS=1：送显示数据/字符
SEND: MOV R2,A              ; 暂存整个字节
 SWAP A                     ; 高4位换到低4位
 ACALL NIB                  ; 先送高半字节
 MOV A,R2
 ACALL NIB                  ; 再送低半字节
 RET
NIB: ANL A,#0FH             ; 只取D4~D7四位
 ORL A,R5                   ; 加入RS电平
 ORL A,#20H                 ; E=1，产生使能高脉冲
 MOV P1,A                   ; 数据、RS、E同时输出到P1
 ANL P1,#0DFH               ; E=0，LCD在下降沿锁存
 MOV R3,#40                 ; 短暂延时等LCD忙完
IB: DJNZ R3,IB
 RET
PUTS: CLR A                 ; DPTR指向ROM中的0结尾字符串
 MOVC A,@A+DPTR
 JZ PUTX                    ; 遇0结束
 ACALL DAT                  ; 输出一个ASCII字符
 INC DPTR
 SJMP PUTS
PUTX: RET
DLY: MOV R6,#250            ; 粗延时子程序：R7×约0.5ms（12MHz）
ID: DJNZ R6,ID
 DJNZ R7,DLY
 RET
ADCRD: CLR P3.0             ; CS=0选ADC；DI复位后为1，CLK复位后为1、下面先拉低
 CLR P3.1                   ; CLK空闲低
 CPL P3.1                   ; 第1个脉冲：送起始位1
 CPL P3.1
 CPL P3.1                   ; 第2个脉冲：DI仍为1，SGL/DIF=1单端
 CPL P3.1
 CLR P3.2                   ; DI=0：ODD/SIGN=0选CH0
 CPL P3.1                   ; 第3个脉冲：送通道选择
 CPL P3.1
 SETB P3.2                  ; DI恢复高，准备下轮起始位
 CLR A                      ; A用于拼接收到的字节
 MOV R2,#8                  ; 连续读8位
ADBIT: CPL P3.1             ; CLK上升，DO数据有效
 MOV C,P3.3                 ; 读DO到进位C
 RLC A                      ; 把C移入A最低位：先收到MSB
 CPL P3.1                   ; CLK回到低电平
 DJNZ R2,ADBIT              ; 8位读完？
 SETB P3.0                  ; CS=1，结束转换
 RET                        ; 返回8位ADC值在A
END
