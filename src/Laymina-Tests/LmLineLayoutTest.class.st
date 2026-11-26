"
I check `LmHorizontalLineLayout` and `LmVerticalLineLayout`: order, gaps and the three alignments.
"
Class {
	#name : 'LmLineLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'private' }
LmLineLayoutTest >> resultOf: aLayout [

	| graph |
	graph := LmGraph new.
	graph layout: aLayout.
	graph nodes: #( 1 2 3 ) extent: [ :each | each * 10 @ (each * 10) ].
	^ graph computeLayout
]

{ #category : 'tests' }
LmLineLayoutTest >> testHorizontalLineAlignsOnEnd [

	| result |
	result := self resultOf: (LmHorizontalLineLayout new
		           alignment: #end;
		           yourself).
	self assert: (#( 1 2 3 ) collect: [ :each | (result boundsOfModel: each) bottom ]) equals: #( 30 30 30 )
]

{ #category : 'tests' }
LmLineLayoutTest >> testHorizontalLineAlignsOnStart [

	| result |
	result := self resultOf: (LmHorizontalLineLayout new
		           alignment: #start;
		           yourself).
	self assert: (#( 1 2 3 ) collect: [ :each | (result boundsOfModel: each) top ]) equals: #( 0 0 0 )
]

{ #category : 'tests' }
LmLineLayoutTest >> testHorizontalLineCentersByDefault [

	| result |
	result := self resultOf: LmHorizontalLineLayout new.
	self assert: (#( 1 2 3 ) collect: [ :each | (result boundsOfModel: each) floatCenter y ]) equals: #( 15 15 15 )
]

{ #category : 'tests' }
LmLineLayoutTest >> testHorizontalLinePutsNodesLeftToRight [

	| result |
	result := self resultOf: (LmHorizontalLineLayout new
		           gap: 5;
		           yourself).
	self assert: (#( 1 2 3 ) collect: [ :each | (result boundsOfModel: each) left ]) equals: #( 0 15 40 )
]

{ #category : 'tests' }
LmLineLayoutTest >> testVerticalLinePutsNodesTopToBottom [

	| result |
	result := self resultOf: (LmVerticalLineLayout new
		           gap: 5;
		           yourself).
	self assert: (#( 1 2 3 ) collect: [ :each | (result boundsOfModel: each) top ]) equals: #( 0 15 40 )
]
