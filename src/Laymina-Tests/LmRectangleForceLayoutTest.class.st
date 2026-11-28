Class {
	#name : 'LmRectangleForceLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmRectangleForceLayoutTest >> boundsIn: aPlacement [

	^ aPlacement level nodes collect: [ :each | aPlacement boundsOf: each ]
]

{ #category : 'private' }
LmRectangleForceLayoutTest >> chainLevel: aCount [

	| graph |
	graph := LmGraph new.
	graph nodes: (1 to: aCount) extent: [ :each | 10 @ 10 ].
	1 to: aCount - 1 do: [ :each | graph addEdgeFromModel: each toModel: each + 1 ].
	^ LmLevel childrenOf: graph
]

{ #category : 'private' }
LmRectangleForceLayoutTest >> nodesOnTheBorderWithWallStrength: aNumber [
	"Lay out a chain of twenty nodes in a rectangle with room to spare, with walls of aNumber strength; answer how many nodes touch its border."

	| placement inner |
	placement := LmRectangleForceLayout new
		             enclosingExtent: 300 @ 300;
		             wallStrength: aNumber;
		             place: (self chainLevel: 20).
	inner := 1 @ 1 corner: 299 @ 299.
	^ ((self boundsIn: placement) reject: [ :each | inner containsRect: each ]) size
]

{ #category : 'tests' }
LmRectangleForceLayoutTest >> testComponentsShareTheRectangle [

	| graph placement rectangle |
	graph := LmGraph new.
	graph nodes: (1 to: 12) extent: [ :each | 10 @ 10 ].
	#( #( 1 2 ) #( 2 3 ) #( 4 5 ) #( 7 8 ) ) do: [ :each | graph addEdgeFromModel: each first toModel: each last ].
	placement := LmRectangleForceLayout new
		             enclosingExtent: 150 @ 150;
		             place: (LmLevel childrenOf: graph).
	rectangle := 0 @ 0 extent: 150 @ 150.
	self assert: ((self boundsIn: placement) allSatisfy: [ :each | rectangle containsRect: each ])
]

{ #category : 'tests' }
LmRectangleForceLayoutTest >> testNodeLargerThanTheRectangleStartsAtItsTopLeft [

	| graph placement |
	graph := LmGraph new.
	graph addNode: #big extent: 300 @ 20.
	placement := LmRectangleForceLayout new
		             enclosingExtent: 100 @ 100;
		             place: (LmLevel childrenOf: graph).
	self assert: (placement boundsOf: (graph nodeFor: #big)) left equals: 0
]

{ #category : 'tests' }
LmRectangleForceLayoutTest >> testNodesStayInsideTheRectangle [

	| placement rectangle |
	placement := LmRectangleForceLayout new
		             enclosingExtent: 200 @ 100;
		             place: (self chainLevel: 40).
	rectangle := 0 @ 0 extent: 200 @ 100.
	self assert: ((self boundsIn: placement) allSatisfy: [ :each | rectangle containsRect: each ])
]

{ #category : 'tests' }
LmRectangleForceLayoutTest >> testWallsKeepNodesAwayFromTheBorder [

	self assert: (self nodesOnTheBorderWithWallStrength: 0.3) < (self nodesOnTheBorderWithWallStrength: 0)
]
