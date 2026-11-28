"
I test `LmEdge`: the weight and minimum length that the layered layout reads, their defaults and the values they accept.
"
Class {
	#name : 'LmEdgeTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'tests' }
LmEdgeTest >> edge [

	| graph |
	graph := LmGraph new.
	graph addNode: #a extent: 10 @ 10.
	graph addNode: #b extent: 10 @ 10.
	^ graph addEdgeFromModel: #a toModel: #b
]

{ #category : 'tests - errors' }
LmEdgeTest >> testFractionalMinimumLengthRaisesError [

	self should: [ self edge minimumLength: 1.5 ] raise: LmInvalidGraphError
]

{ #category : 'tests - errors' }
LmEdgeTest >> testFractionalWeightRaisesError [

	self should: [ self edge weight: 1.5 ] raise: LmInvalidGraphError
]

{ #category : 'tests - errors' }
LmEdgeTest >> testMinimumLengthBelowOneRaisesError [

	self should: [ self edge minimumLength: 0 ] raise: LmInvalidGraphError
]

{ #category : 'tests - errors' }
LmEdgeTest >> testNegativeWeightRaisesError [

	self should: [ self edge weight: -1 ] raise: LmInvalidGraphError
]

{ #category : 'tests' }
LmEdgeTest >> testWeightAndMinimumLengthCanBeChanged [

	| edge |
	edge := self edge.
	edge
		weight: 0;
		minimumLength: 3.
	self assert: edge weight equals: 0.
	self assert: edge minimumLength equals: 3
]

{ #category : 'tests' }
LmEdgeTest >> testWeightAndMinimumLengthDefaultToOne [

	| edge |
	edge := self edge.
	self assert: edge weight equals: 1.
	self assert: edge minimumLength equals: 1
]
