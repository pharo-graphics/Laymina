"
I check that an `LmPlacement` keeps the extent a layout gives a node instead of its own one, through its bounds and its transformations.
"
Class {
	#name : 'LmPlacementTest',
	#superclass : 'TestCase',
	#instVars : [
		'graph'
	],
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmPlacementTest >> level [

	^ LmLevel childrenOf: graph
]

{ #category : 'private' }
LmPlacementTest >> nodeA [

	^ graph nodeFor: #a
]

{ #category : 'running' }
LmPlacementTest >> setUp [

	super setUp.
	graph := LmGraph new.
	graph addNode: #a extent: 10 @ 20
]

{ #category : 'tests' }
LmPlacementTest >> testAddingAPlacementKeepsItsGivenExtents [

	| placement other |
	placement := LmPlacement on: self level.
	other := LmPlacement on: self level.
	other at: self nodeA put: 5 @ 5 extent: 30 @ 20.
	placement addAll: other.
	self assert: (placement boundsOf: self nodeA) equals: (5 @ 5 extent: 30 @ 20)
]

{ #category : 'tests' }
LmPlacementTest >> testExtentGivenByTheLayoutReplacesTheExtentOfTheNode [

	| placement |
	placement := LmPlacement on: self level.
	placement at: self nodeA put: 5 @ 5 extent: 30 @ 20.
	self assert: (placement boundsOf: self nodeA) equals: (5 @ 5 extent: 30 @ 20).
	self assert: (placement centerOf: self nodeA) equals: 20 @ 15.
	self assert: placement bounds equals: (5 @ 5 extent: 30 @ 20)
]

{ #category : 'tests' }
LmPlacementTest >> testNodeKeepsItsOwnExtentByDefault [

	| placement |
	placement := LmPlacement on: self level.
	placement at: self nodeA put: 5 @ 5.
	self assert: (placement boundsOf: self nodeA) equals: (5 @ 5 extent: 10 @ 20)
]

{ #category : 'tests' }
LmPlacementTest >> testTranslatingKeepsTheGivenExtent [

	| placement |
	placement := LmPlacement on: self level.
	placement at: self nodeA put: 5 @ 5 extent: 30 @ 20.
	placement translateBy: 10 @ 0.
	self assert: (placement boundsOf: self nodeA) equals: (15 @ 5 extent: 30 @ 20)
]
