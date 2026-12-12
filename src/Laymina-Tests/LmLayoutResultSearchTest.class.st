"
I test the spatial search of `LmLayoutResult`: `nodesAt:`, `nodeAt:ifNone:` and `nodesIn:`, answered from an R-tree (`CTRTree`) of the absolute node bounds.
setUp lays out `LmSugiyamaLayout sampleNestedBoxes`, so nested nodes are covered: their parent comes first and they are on top.
The index is rebuilt after a node moves (`setBounds:of:`); its use by the Bloc adapter is tested in `Laymina-Bloc-Tests`.
"
Class {
	#name : 'LmLayoutResultSearchTest',
	#superclass : 'TestCase',
	#instVars : [
		'result'
	],
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'helpers' }
LmLayoutResultSearchTest >> nestedNode [

	^ result graph nodes
		  detect: [ :each | each parent isKindOf: LmNode ]
		  ifNone: [ (result instVarNamed: #relativeBounds) keys detect: [ :each | each parent isKindOf: LmNode ] ]
]

{ #category : 'running' }
LmLayoutResultSearchTest >> setUp [

	super setUp.
	result := LmSugiyamaLayout sampleNestedBoxes graph computeLayout
]

{ #category : 'tests' }
LmLayoutResultSearchTest >> testIndexFollowsAMovedNode [

	| node bounds |
	node := self nestedNode parent.
	result nodesAt: 0 @ 0.
	bounds := (result boundsOf: node) translateBy: 5000 @ 0.
	result setBounds: bounds of: node.
	self assert: ((result nodesAt: (result absoluteBoundsOf: node) center) includes: node)
]

{ #category : 'tests' }
LmLayoutResultSearchTest >> testNodeAtAPointOfANestedNodeIsTheNestedNode [

	| node |
	node := self nestedNode.
	self assert: (result nodeAt: (result absoluteBoundsOf: node) center ifNone: [ nil ]) identicalTo: node
]

{ #category : 'tests' }
LmLayoutResultSearchTest >> testNodeAtAPointOutsideAllNodesIsNone [

	self assert: (result nodeAt: -10 @ -10 ifNone: [ #none ]) equals: #none
]

{ #category : 'tests' }
LmLayoutResultSearchTest >> testNodesAtAPointListOuterNodesFirst [

	| node |
	node := self nestedNode.
	self assert: (result nodesAt: (result absoluteBoundsOf: node) center) asArray equals: {
		node parent.
		node }
]

{ #category : 'tests' }
LmLayoutResultSearchTest >> testNodesInARectangleAreThoseTouchingIt [

	| area expected |
	area := 0 @ 0 extent: result extent / 3.
	expected := (result instVarNamed: #relativeBounds) keys select: [ :each | (result absoluteBoundsOf: each) intersects: area ].
	self assertCollection: (result nodesIn: area) hasSameElements: expected
]

{ #category : 'tests' }
LmLayoutResultSearchTest >> testNodesInTheWholeDrawingAreAllNodes [

	self assert: (result nodesIn: result bounds) size equals: (result instVarNamed: #relativeBounds) size
]
