"
I check `LmBlocGraphBuilder`: measured leaf extents, element positions, nesting of child and edge elements, polyline geometry, relayout, and rendering of the default elements.
"
Class {
	#name : 'LmBlocGraphBuilderTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Bloc-Tests',
	#package : 'Laymina-Bloc-Tests'
}

{ #category : 'private' }
LmBlocGraphBuilderTest >> builderWithBoxes [
	"Leaves are plain 20 @ 10 elements."

	| builder |
	builder := LmBlocGraphBuilder new.
	builder nodeShape: [ :each |
		BlElement new
			extent: 20 @ 10;
			yourself ].
	builder layout: (LmHorizontalLineLayout new
		 gap: 5;
		 yourself).
	^ builder
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testBuilderOnAGraphKeepsTheExtentsOfItsNodes [

	| graph builder |
	graph := LmGraph new.
	graph addNode: #a extent: 50 @ 30.
	graph addNode: #b extent: 8 @ 8.
	builder := LmBlocGraphBuilder on: graph.
	builder build forceLayout.
	self assert: (builder elementFor: #a) extent equals: 50 @ 30.
	self assert: (builder elementFor: #b) extent equals: 8 @ 8
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testBuilderOnAGraphUsesItsLayout [

	| graph builder |
	graph := LmGraph new.
	graph layout: (LmVerticalLineLayout new
		 gap: 5;
		 yourself).
	graph nodes: #( #a #b ) extent: [ :each | 20 @ 10 ].
	builder := LmBlocGraphBuilder on: graph.
	builder build forceLayout.
	self assert: (builder elementFor: #b) position equals: 0 @ 15
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testChildElementsLiveInTheirCompoundElement [

	| builder parent |
	builder := self builderWithBoxes.
	builder nodes: #( #p ) children: [ :each |
		each = #p
			ifTrue: [ #( #a ) ]
			ifFalse: [ #(  ) ] ].
	builder build forceLayout.
	parent := builder elementFor: #p.
	self assert: (builder elementFor: #a) parent identicalTo: parent.
	self assert: (builder elementFor: #a) position equals: 10 @ 10.
	self assert: parent extent equals: 40 @ 30
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testDefaultElementsRender [

	| builder form |
	builder := LmBlocGraphBuilder new.
	builder nodes: #( 1 2 ).
	builder graph addEdgeFromModel: 1 toModel: 2.
	form := builder build asForm.
	self assert: form extent equals: builder container extent asIntegerPoint
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testEdgeElementFollowsTheRoute [

	| builder edge element |
	builder := self builderWithBoxes.
	builder nodes: #( #a #b ).
	edge := builder graph addEdgeFromModel: #a toModel: #b.
	builder build forceLayout.
	element := builder edgeElementFor: edge.
	self assert: element parent identicalTo: builder container.
	self assert: element position equals: 20 @ 5.
	self assert: element geometry vertices asArray equals: {
		(0 @ 0).
		(5 @ 0) }
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testEdgeElementLivesInTheCommonContainerElement [

	| builder edge |
	builder := self builderWithBoxes.
	builder nodes: #( #p ) children: [ :each |
		each = #p
			ifTrue: [ #( #a #b ) ]
			ifFalse: [ #(  ) ] ].
	edge := builder graph addEdgeFromModel: #a toModel: #b.
	builder build.
	self assert: (builder edgeElementFor: edge) parent identicalTo: (builder elementFor: #p)
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testElementsArePlacedAsTheResultSays [

	| builder |
	builder := self builderWithBoxes.
	builder nodes: #( #a #b ).
	builder build forceLayout.
	self assert: (builder elementFor: #b) position equals: 25 @ 0.
	self assert: builder container extent equals: 45 @ 10
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testHiddenEdgeHasNoElementInTheGraph [

	| builder |
	builder := self builderWithBoxes.
	builder layout: (LmTreeMapLayout new
		 extent: 200 @ 100;
		 yourself).
	builder nodes: #( #a #b ).
	builder graph addEdgeFromModel: #a toModel: #b.
	builder build.
	self deny: (builder edgeElementFor: builder graph edges first) hasParent
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testLeafElementTakesTheExtentATreeMapGivesIt [

	| builder |
	builder := self builderWithBoxes.
	builder layout: (LmTreeMapLayout new
		 extent: 200 @ 100;
		 yourself).
	builder nodes: #( #a #b ).
	builder build forceLayout.
	self assert: (builder elementFor: #b) extent equals: 100 @ 100
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testLeafExtentIsMeasuredFromItsElement [

	| builder |
	builder := self builderWithBoxes.
	builder nodes: #( #a ).
	builder build.
	self assert: (builder graph nodeFor: #a) extent equals: 20 @ 10
]

{ #category : 'tests' }
LmBlocGraphBuilderTest >> testRelayoutAppliesANewLayout [

	| builder |
	builder := self builderWithBoxes.
	builder nodes: #( #a #b ).
	builder build.
	builder layout: (LmVerticalLineLayout new
		 gap: 5;
		 yourself).
	builder relayout.
	builder container forceLayout.
	self assert: (builder elementFor: #b) position equals: 0 @ 15
]
