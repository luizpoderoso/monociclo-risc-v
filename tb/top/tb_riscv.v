// ============================================================================
//  COMP0415 - Arquitetura de Computadores - UFS/DCOMP - 2026.2
//  Projeto: Processador RISC-V RV32I de ciclo único em Verilog
// ----------------------------------------------------------------------------
//  tb_riscv.v -- testbench do processador (ARQUIVO FORNECIDO - NÃO MODIFIQUE)
//
//  Parâmetros (plusargs, passados pelo Makefile):
//    +PROG=programa.hex   segmento .text (carregado em u_imem.mem, endereço 0)
//    +DATA=dados.hex      segmento .data (carregado em u_dmem.mem, endereço 0x2000)
//    +MAX=N               limite de instruções (padrão 1000000)
//    +VERBOSE             uma linha por instrução (mnemônico e efeitos)
//    +VCD                 grava as formas de onda em onda.vcd
//
//  Papel do testbench (equivalente ao "sistema operacional" do RARS):
//    - zera as memórias, carrega os .hex e aplica o reset;
//    - a cada ciclo, na borda de DESCIDA (sinais combinacionais estáveis),
//      examina a instrução corrente e decide se a borda de subida seguinte
//      deve acontecer (execução) ou se a simulação termina;
//    - atende as chamadas de sistema (ecall) lendo a7/a0 de u_regfile.x;
//    - imprime o rastreamento (+VERBOSE) e o estado final.
//
//  Referências hierárquicas usadas (nomes OBRIGATÓRIOS no projeto do aluno):
//    dut.u_regfile.x[0:31]  dut.u_imem.mem[0:2047]  dut.u_dmem.mem[0:2047]
//    dut.u_imem.fault       dut.u_lsu.addr          dut.u_lsu.fault
// ============================================================================
`timescale 1ns/1ps
`include "riscv_defs.vh"

module tb_riscv;

    // ---- estados de parada (mesmos textos do simulador em C) ---------------
    localparam ST_OK = 0, ST_ECALL = 1, ST_EBREAK = 2, ST_FIM = 3, ST_ILEGAL = 4,
               ST_MEM = 5, ST_PC = 6, ST_LIMITE = 8;

    reg clk = 1'b0;
    reg rst = 1'b1;
    wire        halt_ecall, halt_ebreak, illegal, fault;
    wire [31:0] dbg_pc, dbg_instr;

    riscv_cpu dut (
        .clk(clk), .rst(rst),
        .halt_ecall(halt_ecall), .halt_ebreak(halt_ebreak),
        .illegal(illegal), .fault(fault),
        .dbg_pc(dbg_pc), .dbg_instr(dbg_instr));

    always #5 clk = ~clk;

    // ---- configuração --------------------------------------------------------
    reg [8*512-1:0] prog_arq, dados_arq;
    integer max_instr, verbose, tem_dados;

    // ---- estado da simulação ---------------------------------------------------
    integer n, st, codigo_saida, i, largura, primeiro, ok;
    integer erro_decodificacao;   // 1 se a parada ocorreu antes da execução
    reg [31:0] regs_antes [0:31];
    reg [31:0] a7, a0, end_store, v;
    reg        eh_store, eh_ecall, sai_ecall;

    // =======================================================================
    //  Utilidades de texto
    // =======================================================================
    function [8*48-1:0] descricao(input integer s);
        case (s)
            ST_OK:     descricao = "interrompida";
            ST_ECALL:  descricao = "ecall de término";
            ST_EBREAK: descricao = "ebreak";
            ST_FIM:    descricao = "fim do programa (palavra 0x00000000)";
            ST_ILEGAL: descricao = "ERRO: instrução não suportada";
            ST_MEM:    descricao = "ERRO: acesso inválido à memória";
            ST_PC:     descricao = "ERRO: endereço de instrução inválido";
            ST_LIMITE: descricao = "limite máximo de instruções atingido";
            default:   descricao = "status desconhecido";
        endcase
    endfunction

    function [8*4-1:0] abi(input integer r);
        case (r)
            0: abi = "zero"; 1: abi = "ra  "; 2: abi = "sp  "; 3: abi = "gp  ";
            4: abi = "tp  "; 5: abi = "t0  "; 6: abi = "t1  "; 7: abi = "t2  ";
            8: abi = "s0  "; 9: abi = "s1  "; 10: abi = "a0  "; 11: abi = "a1  ";
            12: abi = "a2  "; 13: abi = "a3  "; 14: abi = "a4  "; 15: abi = "a5  ";
            16: abi = "a6  "; 17: abi = "a7  "; 18: abi = "s2  "; 19: abi = "s3  ";
            20: abi = "s4  "; 21: abi = "s5  "; 22: abi = "s6  "; 23: abi = "s7  ";
            24: abi = "s8  "; 25: abi = "s9  "; 26: abi = "s10 "; 27: abi = "s11 ";
            28: abi = "t3  "; 29: abi = "t4  "; 30: abi = "t5  "; default: abi = "t6  ";
        endcase
    endfunction

    // Desmontador (somente simulação): produz o mnemônico no formato da
    // especificação, ex.: "addi x1, x0, 5", "lw x5, -4(x8)", "beq x1, x2, -8".
    function [8*64-1:0] desmontar(input [31:0] w);
        reg [6:0] op; reg [2:0] f3; reg [6:0] f7;
        integer rd, rs1, rs2, ii, is, ib, ij;
        reg [8*8-1:0] nm;
        reg [8*64-1:0] txt;          // ALTERADO: texto montado aqui e copiado no final
        begin
            op = w[6:0]; f3 = w[14:12]; f7 = w[31:25];
            rd = w[11:7]; rs1 = w[19:15]; rs2 = w[24:20];
            ii = $signed({{20{w[31]}}, w[31:20]});
            is = $signed({{20{w[31]}}, w[31:25], w[11:7]});
            ib = $signed({{19{w[31]}}, w[31], w[7], w[30:25], w[11:8], 1'b0});
            ij = $signed({{11{w[31]}}, w[31], w[19:12], w[20], w[30:21], 1'b0});
            txt = "<inválida>";
            case (op)
            `OP_LUI:   $sformat(txt, "lui x%0d, 0x%0h", rd, w[31:12]);
            `OP_AUIPC: $sformat(txt, "auipc x%0d, 0x%0h", rd, w[31:12]);
            `OP_JAL:   $sformat(txt, "jal x%0d, %0d", rd, ij);
            `OP_JALR:  if (f3 == 0) $sformat(txt, "jalr x%0d, %0d(x%0d)", rd, ii, rs1);
            `OP_BRANCH: begin
                case (f3)
                    0: nm = "beq"; 1: nm = "bne"; 4: nm = "blt"; 5: nm = "bge";
                    6: nm = "bltu"; 7: nm = "bgeu"; default: nm = "";
                endcase
                if (nm != "") $sformat(txt, "%0s x%0d, x%0d, %0d", nm, rs1, rs2, ib);
            end
            `OP_LOAD: begin
                case (f3)
                    0: nm = "lb"; 1: nm = "lh"; 2: nm = "lw"; 4: nm = "lbu"; 5: nm = "lhu";
                    default: nm = "";
                endcase
                if (nm != "") $sformat(txt, "%0s x%0d, %0d(x%0d)", nm, rd, ii, rs1);
            end
            `OP_STORE: begin
                case (f3)
                    0: nm = "sb"; 1: nm = "sh"; 2: nm = "sw"; default: nm = "";
                endcase
                if (nm != "") $sformat(txt, "%0s x%0d, %0d(x%0d)", nm, rs2, is, rs1);
            end
            `OP_IMM: begin
                case (f3)
                    0: nm = "addi"; 2: nm = "slti"; 3: nm = "sltiu"; 4: nm = "xori";
                    6: nm = "ori"; 7: nm = "andi";
                    1: nm = (f7 == 7'b0000000) ? "slli" : "";
                    5: nm = (f7 == 7'b0000000) ? "srli" : (f7 == 7'b0100000) ? "srai" : "";
                    default: nm = "";
                endcase
                if (f3 == 1 || f3 == 5) ii = rs2;          // shamt = instr[24:20]
                if (nm != "") $sformat(txt, "%0s x%0d, x%0d, %0d", nm, rd, rs1, ii);
            end
            `OP_R: begin
                nm = "";
                if (f7 == 7'b0000000)
                    case (f3)
                        0: nm = "add"; 1: nm = "sll"; 2: nm = "slt"; 3: nm = "sltu";
                        4: nm = "xor"; 5: nm = "srl"; 6: nm = "or"; default: nm = "and";
                    endcase
                else if (f7 == 7'b0100000 && f3 == 0) nm = "sub";
                else if (f7 == 7'b0100000 && f3 == 5) nm = "sra";
                if (nm != "") $sformat(txt, "%0s x%0d, x%0d, x%0d", nm, rd, rs1, rs2);
            end
            `OP_FENCE:  if (f3 == 0) txt = "fence";
            `OP_SYSTEM: if (w == `INSTR_ECALL) txt = "ecall";
                        else if (w == `INSTR_EBREAK) txt = "ebreak";
            default: ;
            endcase
            desmontar = txt;         // ALTERADO: devolve o texto montado
        end
    endfunction

    // número de caracteres de um texto armazenado em vetor (sem os zeros à esquerda)
    function integer comprimento(input [8*64-1:0] t);
        integer k;
        begin
            comprimento = 0;
            for (k = 63; k >= 0; k = k - 1)
                if (comprimento == 0 && t[8*k +: 8] != 8'd0) comprimento = k + 1;
        end
    endfunction

    // =======================================================================
    //  Leitura de memória/registradores (direto do projeto do aluno)
    // =======================================================================
    function [7:0] ler_byte(input [31:0] a);
        reg [31:0] w;
        begin
            if (a >= `DATA_BASE) w = dut.u_dmem.mem[(a - `DATA_BASE) >> 2];
            else                 w = dut.u_imem.mem[a >> 2];
            ler_byte = w >> (8 * a[1:0]);
        end
    endfunction

    // =======================================================================
    //  Carga dos arquivos .hex (uma palavra hexadecimal por linha)
    // =======================================================================
    task carregar(input [8*512-1:0] arq, input integer na_dmem, output integer resultado);
        integer fd, r, idx;
        reg [31:0] w;
        begin
            resultado = 1;
            idx = 0;
            fd = $fopen(arq, "r");
            if (fd == 0) begin
                resultado = 0;
            end else begin
                r = $fscanf(fd, " %h", w);
                while (r == 1 && resultado == 1) begin
                    if (idx >= 2048) resultado = 0;
                    else begin
                        if (na_dmem) dut.u_dmem.mem[idx] = w;
                        else         dut.u_imem.mem[idx] = w;
                        idx = idx + 1;
                        r = $fscanf(fd, " %h", w);
                    end
                end
                // finaliza se achar caractére não hexadecimal e não for o final do arquivo
                if (r == 0 && !$feof(fd)) resultado = 0;
                $fclose(fd);
            end
        end
    endtask

    // =======================================================================
    //  Linha do modo verbose
    // =======================================================================
    task efeito;
        integer k;
        begin
            if (primeiro) begin
                for (k = largura; k < 28; k = k + 1) $write(" ");
                primeiro = 0;
            end
            $write(" | ");
        end
    endtask

    task linha_antes;
        reg [8*64-1:0] t;
        begin
            t = desmontar(dbg_instr);
            $write("[%0d%0d%0d%0d%0d%0d] 0x%h: %h  %0s",
                   (n + 1) / 100000 % 10, (n + 1) / 10000 % 10, (n + 1) / 1000 % 10,
                   (n + 1) / 100 % 10, (n + 1) / 10 % 10, (n + 1) % 10,
                   dbg_pc, dbg_instr, t);
            largura = comprimento(t);
            if (eh_ecall) begin
                primeiro = 1;
                efeito;
                $write("a7=%0d\n", a7);
                largura = 0;
            end
        end
    endtask

    task linha_depois(input integer executou_ok);
        integer k;
        begin
            primeiro = 1;
            if (eh_ecall) largura = -1;
            for (k = 0; k < 32; k = k + 1) begin
                v = dut.u_regfile.x[k];
                if (v !== regs_antes[k]) begin
                    if (largura < 0) begin
                        largura = 0;
                        $write("                                     ");
                    end
                    efeito;
                    $write("x%0d=0x%h (%0d)", k, v, $signed(v));
                end
            end
            if (eh_store && executou_ok && end_store >= `DATA_BASE && end_store <= `DATA_END) begin
                efeito;
                v = dut.u_dmem.mem[(end_store - `DATA_BASE) >> 2];
                case (dbg_instr[13:12])
                    2'b00:   $write("M[0x%h]=0x%h", end_store, ler_byte(end_store));
                    2'b01:   $write("M[0x%h]=0x%h", end_store,
                                    {ler_byte(end_store + 1), ler_byte(end_store)});
                    default: $write("M[0x%h]=0x%h", end_store, v);
                endcase
            end
            if (eh_ecall) begin
                if (!primeiro || a7 == 1 || a7 == 4 || a7 == 11) $write("\n");
            end else begin
                $write("\n");
            end
        end
    endtask

    // =======================================================================
    //  Estado final
    // =======================================================================
    task estado_final;
        integer k, nenhum;
        reg [31:0] ra, rb, ende;
        begin
            $display("");
            $display("==================== ESTADO FINAL ====================");
            $display("Motivo da parada      : %0s", descricao(st));
            $display("Instruções executadas : %0d", n);
            $display("PC final              : 0x%h", dbg_pc);
            if (st == ST_ECALL)
                $display("Código de saída       : %0d", codigo_saida);
            $display("Banco de registradores (u_regfile.x)   PC = 0x%h", dbg_pc);
            for (k = 0; k < 16; k = k + 1) begin
                ra = dut.u_regfile.x[k];
                rb = dut.u_regfile.x[k + 16];
                $display("  x%0d%0s %0s 0x%h %d    x%0d %0s 0x%h %d",
                         k, (k < 10) ? " " : "", abi(k), ra, $signed(ra),
                         k + 16, abi(k + 16), rb, $signed(rb));
            end
            if (dut.u_regfile.x[0] !== 32'd0)
                $display("  AVISO: x0 diferente de zero!");
            $display("Memória de dados e pilha (palavras não nulas em 0x00002000-0x00003fff):");
            nenhum = 1;
            for (k = 0; k < 2048; k = k + 1) begin
                v = dut.u_dmem.mem[k];
                if (v !== 32'd0) begin
                    ende = `DATA_BASE + 4 * k;
                    $display("  0x%h: 0x%h %d", ende, v, $signed(v));
                    nenhum = 0;
                end
            end
            if (nenhum) $display("  (nenhuma)");
            $display("======================================================");
        end
    endtask

    // =======================================================================
    //  Programa principal
    // =======================================================================
    initial begin
        if (!$value$plusargs("PROG=%s", prog_arq)) prog_arq = "programa.hex";
        tem_dados = $value$plusargs("DATA=%s", dados_arq);
        if (!$value$plusargs("MAX=%d", max_instr)) max_instr = 1000000;
        verbose = $test$plusargs("VERBOSE");
        if ($test$plusargs("VCD")) begin
            $dumpfile("onda.vcd");
            $dumpvars(0, tb_riscv);
        end

        // memórias zeradas e carga dos segmentos
        for (i = 0; i < 2048; i = i + 1) begin
            dut.u_imem.mem[i] = 32'd0;
            dut.u_dmem.mem[i] = 32'd0;
        end
        carregar(prog_arq, 0, ok);
        if (!ok) begin
            $display("Falha ao carregar '%0s': ERRO: falha ao ler arquivo", prog_arq);
            $finish;
        end
        if (tem_dados) begin
            carregar(dados_arq, 1, ok);
            if (!ok) begin
                $display("Falha ao carregar '%0s': ERRO: falha ao ler arquivo", dados_arq);
                $finish;
            end
        end

        // reset síncrono: ativo durante a primeira borda de subida
        rst = 1'b1;
        @(posedge clk);
        @(negedge clk);
        rst = 1'b0;

        n = 0; st = ST_OK; codigo_saida = 0; erro_decodificacao = 0;
        while (st == ST_OK) begin
            // ---- 1) busca/decodificação: paradas antes de executar --------------
            if (n >= max_instr)                 st = ST_LIMITE;
            else if (dut.u_imem.fault === 1'b1) st = ST_PC;
            else if (dbg_instr == 32'd0)        st = ST_FIM;
            else if (illegal !== 1'b0) begin    st = ST_ILEGAL; erro_decodificacao = 1; end

            if (st == ST_OK) begin
                // ---- 2) preparação da linha e dos efeitos -----------------------
                for (i = 0; i < 32; i = i + 1) regs_antes[i] = dut.u_regfile.x[i];
                a7 = dut.u_regfile.x[17];
                a0 = dut.u_regfile.x[10];
                eh_ecall  = (halt_ecall === 1'b1);
                eh_store  = (dbg_instr[6:0] == `OP_STORE);
                end_store = dut.u_lsu.addr;
                sai_ecall = 1'b0;
                if (verbose) linha_antes;

                // ---- 3) execução ------------------------------------------------
                if (halt_ebreak === 1'b1) begin
                    st = ST_EBREAK;                     // PC permanece no ebreak
                end else if (eh_ecall) begin
                    case (a7)
                        1:  $write("%0d", $signed(a0));
                        11: $write("%c", a0[7:0]);
                        4: begin
                            v = a0;
                            while (st == ST_OK && ler_byte(v) != 8'd0) begin
                                if (v > `DATA_END) st = ST_MEM;
                                else begin $write("%c", ler_byte(v)); v = v + 1; end
                            end
                        end
                        10: begin sai_ecall = 1'b1; codigo_saida = 0; end
                        93: begin sai_ecall = 1'b1; codigo_saida = $signed(a0); end
                        default: st = ST_ILEGAL;        // serviço não suportado
                    endcase
                end else if (fault === 1'b1) begin
                    st = ST_MEM;                        // erro do load/store
                end

                if (st == ST_OK) begin
                    @(posedge clk);                     // a instrução é concluída
                    @(negedge clk);
                end
                n = n + 1;
                if (verbose) linha_depois(st == ST_OK);
                if (st == ST_OK && sai_ecall) st = ST_ECALL;
            end
        end

        if (verbose) begin
            if (st == ST_ILEGAL && erro_decodificacao)
                $display("*** %0s: 0x%h em PC=0x%h ***", descricao(st), dbg_instr, dbg_pc);
            else
                $display("*** %0s ***", descricao(st));
        end
        estado_final;
        $finish;
    end
endmodule
