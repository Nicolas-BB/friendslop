class_name ClientVerdict
extends RefCounted
## What the client thought of the commercial: a grade for each request, the stars and the
## comments (NV6-A, EN4-A, EN5-A). Only numbers go through the network.

## The value is how many points it is worth.
enum Grade { WRONG, ALMOST, RIGHT }

## By the points of the three requests, from 0 to 6.
const STARS: Array[int] = [1, 2, 2, 3, 4, 4, 5]
## For each request, in the order of [method ClientRequest.get_all]: when it is right, and
## what the client wanted when it is not.
const COMMENTS: Array[Array] = [
	[
		"Refrescou até a minha vertigem!",
		"Eu queria alguém BEBENDO a latinha em cima de um TELHADO!"
	],
	["O patinho no lago! Chorei no escritório.", "Eu queria o PATO no LAGO do parque!"],
	["Cansei só de olhar. Genial!", "Eu queria alguém CAÍDO na QUADRA, com a BOLA do lado!"],
	["Café com vista. Que requinte!", "Eu queria a CANECA lá no alto da OBRA!"],
	["Quero trabalhar nessa fonte também!", "Eu queria a CADEIRA de escritório do lado da FONTE!"],
	["Um cone no palco. Que presença!", "Eu queria o CONE no CORETO do parque!"],
	["Isso é amizade. E dor nas costas.", "Eu queria alguém CARREGANDO um colega caído no PARQUE!"],
	["Decolou! Nem quero saber quem paga.", "Eu queria o COMPUTADOR voando de cima de um TELHADO!"],
	["Um cochilo nas alturas. Lindo!", "Eu queria alguém CAÍDO num TELHADO, com uma ALMOFADA!"],
	["Foi tão rápido que pedi replay!", "Eu queria alguém CORRENDO no BECO, com a latinha na mão!"],
	["Um pufe no mercado. Já me sinto em casa.", "Eu queria o PUFE dentro do MERCADINHO!"],
	["Os preços pularam mesmo!", "Eu queria alguém PULANDO no MERCADINHO, com uma CAIXA!"],
]
## By the number of stars, from 1 to 5.
const MESSAGES: Array[String] = [
	"O que foi ISSO?! Vou fingir que nunca recebi esse vídeo.",
	"Eu esperava mais. Meu cachorro assistiu e pediu para sair da sala.",
	"Ficou... ok. Metade da sala aplaudiu. A outra metade estava dormindo.",
	"Muito bom! Minha mãe assistiu duas vezes. Faltou pouco!",
	"PERFEITO! Quero vocês em todos os meus comerciais!",
]

## The places of the requests in [method ClientRequest.get_all].
var requests: Array[int] = []
var grades: Array[int] = []


func _init(new_requests: Array[int] = [], new_grades: Array[int] = []) -> void:
	requests = new_requests
	grades = new_grades


## Returns null when it makes no sense.
static func from_data(data: Array) -> ClientVerdict:
	if data.size() != 2 or not data[0] is PackedInt32Array or not data[1] is PackedInt32Array:
		return null
	if data[0].size() != ClientRequests.COUNT or data[1].size() != ClientRequests.COUNT:
		return null
	var verdict := ClientVerdict.new()
	for i in ClientRequests.COUNT:
		if data[0][i] < 0 or data[0][i] >= COMMENTS.size() or not data[1][i] in Grade.values():
			return null
		verdict.requests.append(data[0][i])
		verdict.grades.append(data[1][i])
	return verdict


func to_data() -> Array:
	return [PackedInt32Array(requests), PackedInt32Array(grades)]


func get_stars() -> int:
	var points := 0
	for grade in grades:
		points += grade
	return STARS[points]


func get_message() -> String:
	return MESSAGES[get_stars() - 1]


## What the client says about the request number [param index] of this trip.
func get_comment(index: int) -> String:
	var comments := COMMENTS[requests[index]]
	return comments[0] if grades[index] == Grade.RIGHT else comments[1]
