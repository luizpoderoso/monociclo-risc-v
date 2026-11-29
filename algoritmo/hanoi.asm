.globl main

.data
origem: .word 3, 2, 1 	# define os discos que estarão na torre de origem
destino: .space 12 		# aloca 12 bytes para a torre de destino (3 discos)
auxiliar: .space 12 	# aloca 12 bytes para a torre auxiliar (3 discos)

.text
main:
	li s11, 1 		# constante '1' (serve para a verificação do caso base 'n == 1')

	la s0, origem 	# base_origem
	li s1, 2 		# idx_topo_origem

	la s2, destino	# base_destino
	li s3, -1 		# idx_topo_destino

	la s4, auxiliar # base_auxiliar
	li s5, -1 		# idx_topo_auxiliar

	addi s6, x0, 3 	# n = número de discos
	
	jal hanoi 		# chama a função recursiva de fato
	fim: j fim 		# laço infinito: mantém o PC parado (substitui o ecall de saída)

mover:  				# move o disco do topo da torre de origem (s0/s1) para o topo da torre de destino (s2/s3)
	slli t0, s1, 2 		# t0 <- offset do endereço do topo da torre de origem (idx << 2)
	add t0, s0, t0 		# t0 <- endereço do topo da torre de origem
	lw t1, 0(t0) 		# t1 <- disco armazenado no endereço do topo da torre de origem
	# sw zero, 0(t0)	# opcional, serve pra limpar posição do elemento a ser movido
	addi s1, s1, -1 	# decrementa idx_topo_origem (disco removido)
	
	addi s3, s3, 1 		# aumenta o idx do topo da torre de destino
	slli t0, s3, 2 		# t0 <- offset do endereço do topo da torre de destino (idx << 2)
	add t0, s2, t0 		# t0 <- endereço do topo da torre de destino
	sw t1, 0(t0) 		# mem[t0] <- t1 (coloca o disco no topo da torre de destino)
	
	ret 				# retorna para o endereço em 'ra'

hanoi: 	# move 'n' discos (s6) da origem (s0/s1) para o destino (s2/s3), usando a auxiliar (s4/s5)
		# se só houver um disco a ser movido, move ele da torre de origem para a de destino
	beq s6, s11, mover 	# chamada na cauda (o ret de mover volta direto para quem chamou hanoi)

	addi sp, sp, -8 	# abre duas posições na stack
	sw s6, 0(sp) 		# guarda o 'n' (número de discos que serão movidos na recursão) na stack
	sw ra, 4(sp) 		# guarda o 'ra' (endereço de retorno) na stack
	
	# o bloco de instruções abaixo alterna os ponteiros da torre auxiliar e torre de destino
	# essa troca serve para mover 'n - 1' discos para a torre auxiliar
	mv t0, s2 		# t0 <- base_destino
	mv t1, s3 		# t1 <- idx_topo_destino
	mv s2, s4 		# base_destino <- base_auxiliar
	mv s3, s5 		# idx_topo_destino <- idx_topo_auxiliar
	mv s4, t0 		# base_auxiliar <- base_destino (guardado temporariamente em t0)
	mv s5, t1 		# idx_topo_auxiliar <- idx_topo_destino (guardado temporariamente em t1)
	addi s6, s6, -1 # n <- n - 1
	
	jal hanoi # chama hanoi com 'n - 1' discos da torre de origem para a torre auxiliar
	
	# desfaz a troca anterior (destino e auxiliar voltam aos registradores originais)
	mv t0, s2 	# t0 <- base que está em s2 (auxiliar)
	mv t1, s3 	# t1 <- índice que está em s3 (auxiliar)
	mv s2, s4 	# s2 volta a ser base_destino
	mv s3, s5 	# s3 volta a ser idx_topo_destino
	mv s4, t0 	# s4 volta a ser base_auxiliar
	mv s5, t1 	# s5 volta a ser idx_topo_auxiliar
	
	jal mover # move o disco que sobrou na torre de origem para a de destino
	
	# o bloco seguinte alterna as torres de origem e auxiliar
	# essa troca serve para mover 'n - 1' discos da torre auxiliar para a de destino
	mv t0, s0 		# t0 <- base_origem
	mv t1, s1 		# t1 <- idx_topo_origem
	mv s0, s4 		# base_origem <- base_auxiliar
	mv s1, s5 		# idx_topo_origem <- idx_topo_auxiliar
	mv s4, t0 		# base_auxiliar <- base_origem (guardado temporariamente em t0)
	mv s5, t1 		# idx_topo_auxiliar <- idx_topo_origem (guardado temporariamente em t1)
	
	lw s6, 0(sp) 	# recupera 'n' (número de discos) da recursão atual
	addi s6, s6, -1 # n <- n - 1
	
	jal hanoi # hanoi com 'n - 1' discos da torre auxiliar para a torre de destino
	
	# desfaz a troca anterior (origem e auxiliar voltam aos registradores originais)
	mv t0, s0 		# t0 <- base que está em s0 (auxiliar)
	mv t1, s1 		# t1 <- índice que está em s1 (auxiliar)
	mv s0, s4 		# s0 volta a ser base_origem
	mv s1, s5 		# s1 volta a ser idx_topo_origem
	mv s4, t0 		# s4 volta a ser base_auxiliar
	mv s5, t1 		# s5 volta a ser idx_topo_auxiliar
	
	lw ra, 4(sp) 	# recupera o 'ra' da recursão atual
	addi sp, sp, 8 	# libera as duas posições da stack
	
	ret # retorna